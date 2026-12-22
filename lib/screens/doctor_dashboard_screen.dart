import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import 'booking_screen.dart';
import '../services/doctor_workspace_service.dart';
import '../services/slice5_store.dart';
import 'doctor_workspace_tabs.dart';
import 'slice5_clinical.dart';
import 'slice5_screens.dart' show ReviewsScreen;
import '../design_system/motion.dart';

/// Doctor workspace: Dashboard / Cases / Schedule / Consults /
/// Follow-ups / Clinical / Messages / Profile (availability lives in
/// Profile).
///
/// Only accounts whose `users/{uid}` document has `role: 'doctor'`
/// enter the workspace: appointments are read from Firestore
/// `appointments where doctorId == uid` and status changes are saved
/// there. Everyone else gets an honest locked screen explaining how
/// to register as a doctor — there are no generated patients.
class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});
  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int _tab = 0;
  bool _checkingRole = true;
  bool _isDoctor = false;
  Map<String, dynamic> _profile = {};

  String? get _uid => FirebaseAuthService.uid;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await LocalStore.ensureLoaded();
    final uid = _uid;
    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        _profile = doc.data() ?? {};
        _isDoctor = _profile['role'] == 'doctor';
      } catch (_) {
        _isDoctor = false;
      }
    }
    if (mounted) setState(() => _checkingRole = false);
  }

  Future<bool> _setStatus(
    Map<String, dynamic> appt,
    String status, {
    bool notify = true,
  }) async {
    if (_isDoctor && _uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('appointments')
            .doc('${appt['id']}')
            .update({'status': status});
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not update — check your connection.'),
            ),
          );
        }
        return false;
      }
    } else {
      return false;
    }
    if (mounted) {
      setState(() {});
      if (notify) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Case marked $status.')));
      }
    }
    return true;
  }

  /// Completing a case offers a follow-up straight away, so the
  /// post-visit workflow is never a dead end.
  Future<void> _completeCase(
    Map<String, dynamic> appt, {
    required bool sampleMode,
  }) async {
    final done = await _setStatus(appt, 'completed');
    if (!done || !mounted) return;
    final wants = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Schedule a follow-up?'),
        content: Text(
          'Book a recheck for ${appt['petName']} so it lands in your '
          'Follow-ups list with a due date.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Schedule follow-up'),
          ),
        ],
      ),
    );
    if (wants == true && mounted) {
      await showFollowUpDialog(
        context,
        sampleMode: sampleMode,
        doctorUid: _uid,
        fromCase: appt,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColors.background,
      appBar: AppBar(
        backgroundColor: BColors.background,
        title: const Text('Doctor dashboard'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: _checkingRole
            ? const SkeletonList(count: 3)
            : _isDoctor
            ? StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('appointments')
                    .where('doctorId', isEqualTo: _uid)
                    .snapshots(),
                builder: (context, snap) {
                  final cases =
                      <Map<String, dynamic>>[
                        if (snap.hasData)
                          for (final d in snap.data!.docs)
                            {...d.data(), 'id': d.id},
                      ]..sort(
                        (a, b) =>
                            '${a['dateIso']}'.compareTo('${b['dateIso']}'),
                      );
                  return _body(
                    cases,
                    note: snap.hasError
                        ? 'Could not load appointments from the cloud.'
                        : null,
                  );
                },
              )
            : _locked(),
      ),
      bottomNavigationBar: !_isDoctor || _checkingRole
          ? null
          : NavigationBar(
              // Eight destinations: slightly smaller labels so none wrap.
              labelTextStyle: WidgetStateProperty.all(
                const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
              ),
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_rounded),
                  label: 'Home',
                  tooltip: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_shared_rounded),
                  label: 'Cases',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_rounded),
                  label: 'Dates',
                  tooltip: 'Schedule',
                ),
                NavigationDestination(
                  icon: Icon(Icons.medical_services_rounded),
                  label: 'Visits',
                  tooltip: 'Consultations',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_repeat_rounded),
                  label: 'Recheck',
                  tooltip: 'Follow-ups',
                ),
                NavigationDestination(
                  icon: Icon(Icons.medical_information_rounded),
                  label: 'Records',
                  tooltip: 'Clinical records',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_rounded),
                  label: 'Chats',
                  tooltip: 'Messages',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }

  Widget _locked() {
    final signedIn = FirebaseAuthService.isSignedIn;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      child: Column(
        children: [
          const Icon(
            Icons.medical_services_rounded,
            size: 56,
            color: BColors.burgundy,
          ),
          const SizedBox(height: 16),
          const Text(
            'Doctor account required',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            signedIn
                ? 'Your account is not registered as a doctor, so '
                      'there is no patient queue to show. Register '
                      'with a doctor account (or ask an admin to set '
                      'your role to "doctor"), complete your profile '
                      'and upload credentials, and appointment '
                      'requests from pet owners will appear here.'
                : 'Sign in with a doctor account to open your '
                      'workspace. New doctors can register from the '
                      'sign-up screen by choosing the Doctor role.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: BColors.muted, height: 1.45),
          ),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () => Navigator.of(context).pushNamed('/doctors'),
            child: const Text('Browse doctors & directory'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  Widget _body(List<Map<String, dynamic>> cases, {String? note}) {
    return Column(
      children: [
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: StatusBanner(text: note),
          ),
        Expanded(
          child: FadeSlideSwitcher(
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => _dashboardTab(cases),
                1 => _casesTab(cases),
                2 => _scheduleTab(cases),
                3 => ConsultationsTab(
                  sampleMode: false,
                  doctorUid: _uid,
                  cases: cases,
                  onOpenCases: () => setState(() => _tab = 1),
                  onConsultCompleted: (consult) async {
                    final linked = cases
                        .where((c) => c['id'] == consult['appointmentId'])
                        .firstOrNull;
                    if (linked != null && linked['status'] == 'confirmed') {
                      await _setStatus(linked, 'completed', notify: false);
                    }
                  },
                ),
                4 => FollowUpsTab(
                  sampleMode: false,
                  doctorUid: _uid,
                  cases: cases,
                ),
                5 => const DoctorClinicalTab(sampleMode: false),
                6 => const _MessagesTab(),
                _ => _profileTab(),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _dashboardTab(List<Map<String, dynamic>> cases) {
    final today = DateTime.now();
    final todayIso =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    int count(String status) =>
        cases.where((c) => c['status'] == status).length;
    final todays = cases.where((c) => c['dateIso'] == todayIso).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: [
        Text(
          'Welcome, ${FirebaseAuthService.displayName}',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: BColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your appointment queue.',
          style: const TextStyle(color: BColors.muted),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            _StatCard(
              icon: Icons.today_rounded,
              label: 'Today',
              value: '$todays',
              onTap: () => setState(() => _tab = 2),
            ),
            _StatCard(
              icon: Icons.hourglass_top_rounded,
              label: 'Requested',
              value: '${count('requested')}',
              onTap: () => setState(() => _tab = 1),
            ),
            _StatCard(
              icon: Icons.event_available_rounded,
              label: 'Confirmed',
              value: '${count('confirmed')}',
              onTap: () => setState(() => _tab = 1),
            ),
            _StatCard(
              icon: Icons.task_alt_rounded,
              label: 'Completed',
              value: '${count('completed')}',
              onTap: () => setState(() => _tab = 1),
            ),
          ].revealed(),
        ),
        const SizedBox(height: 20),
        ScrollReveal(
          index: 1,
          child: Card(
            margin: EdgeInsets.zero,
            color: BColors.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Case mix',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBarChart(
                    data: [
                      VetBarDatum('Today', todays.toDouble()),
                      VetBarDatum('Requested', count('requested').toDouble()),
                      VetBarDatum('Confirmed', count('confirmed').toDouble()),
                      VetBarDatum('Completed', count('completed').toDouble()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: BColors.surface,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.medical_services_rounded,
                  color: BColors.burgundy,
                ),
                title: const Text('Consultations'),
                subtitle: const Text(
                  'Start, run and complete visits from confirmed cases',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => setState(() => _tab = 3),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.event_repeat_rounded,
                  color: BColors.burgundy,
                ),
                title: const Text('Follow-ups'),
                subtitle: const Text(
                  'Rechecks grouped by overdue, due today and upcoming',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => setState(() => _tab = 4),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.schedule_rounded,
                  color: BColors.burgundy,
                ),
                title: const Text('Availability'),
                subtitle: Text(
                  DoctorAvailability.fromMap(_profile['availability']).summary,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => setState(() => _tab = 7),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _ReviewsSummary(isDoctor: _isDoctor, uid: _uid),
        const SizedBox(height: 20),
        const Text(
          'Next up',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (cases.isEmpty)
          EmptyState(
            icon: Icons.event_busy_rounded,
            title: 'No appointments yet',
            message:
                'When pet owners book with you, requests land here for '
                'confirmation. Complete your profile and upload your '
                'credentials so owners can find and book you.',
            actionLabel: 'Complete profile & credentials',
            onAction: () => setState(() => _tab = 7),
          )
        else
          for (final c in cases.take(3)) ...[
            ScrollReveal(
              child: AppointmentCard(appointment: c, actions: _actionsFor(c)),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  List<Widget> _actionsFor(Map<String, dynamic> c) {
    final status = '${c['status'] ?? 'requested'}';
    const sampleMode = false;
    return [
      if (status == 'requested') ...[
        TextButton(
          onPressed: () => _setStatus(c, 'confirmed'),
          child: const Text('Confirm'),
        ),
        TextButton(
          onPressed: () => _setStatus(c, 'cancelled'),
          child: const Text('Decline'),
        ),
      ] else if (status == 'confirmed') ...[
        TextButton(
          onPressed: () => startConsultationFlow(
            context,
            appointment: c,
            sampleMode: sampleMode,
            doctorUid: _uid,
          ),
          child: const Text('Consult'),
        ),
        TextButton(
          onPressed: () => _completeCase(c, sampleMode: sampleMode),
          child: const Text('Complete'),
        ),
      ],
    ];
  }

  Widget _casesTab(List<Map<String, dynamic>> cases) {
    if (cases.isEmpty) {
      return EmptyState(
        icon: Icons.folder_open_rounded,
        title: 'No cases yet',
        message:
            'Appointment requests assigned to you will appear here. '
            'You can still document visits in the Clinical tab (SOAP '
            'notes, prescriptions, lab requests).',
        actionLabel: 'Open clinical tools',
        onAction: () => setState(() => _tab = 5),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: [
        for (final c in cases) ...[
          ScrollReveal(
            child: AppointmentCard(appointment: c, actions: _actionsFor(c)),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _scheduleTab(List<Map<String, dynamic>> cases) {
    if (cases.isEmpty) {
      return const EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Nothing scheduled',
        message: 'Your upcoming appointments will be grouped by day here.',
      );
    }
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final c in cases) {
      byDay.putIfAbsent('${c['dateIso']}', () => []).add(c);
    }
    final days = byDay.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: [
        for (final day in days) ...[
          Text(
            day,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final c in byDay[day]!) ...[
            ScrollReveal(
              child: AppointmentCard(appointment: c, actions: _actionsFor(c)),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _profileTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: [
        _DoctorProfileForm(
          uid: _uid!,
          initial: _profile,
          onSaved: (p) => setState(() => _profile = p),
          embedded: true,
        ),
        const SizedBox(height: 20),
        AvailabilityEditor(uid: _uid!, initial: _profile['availability']),
        const SizedBox(height: 20),
        const CredentialUploadCard(),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => PressScale(
    child: Card(
      margin: EdgeInsets.zero,
      color: BColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: BColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: BColors.burgundy),
              const SizedBox(height: 8),
              AnimatedCounter(
                value: int.tryParse(value) ?? 0,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: BColors.ink,
                ),
              ),
              Text(label, style: const TextStyle(color: BColors.muted)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Messages: reads Firestore `messages` where the doctor is a
/// participant and can reply in-thread.
class _MessagesTab extends StatefulWidget {
  const _MessagesTab();
  @override
  State<_MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<_MessagesTab> {
  final _input = TextEditingController();
  String? _threadOtherUid;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _sendReal() async {
    final uid = FirebaseAuthService.uid;
    final other = _threadOtherUid;
    final text = _input.text.trim();
    if (uid == null || other == null || text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('messages').add({
        'participants': [uid, other],
        'senderUid': uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'createdAtIso': DateTime.now().toUtc().toIso8601String(),
      });
      _input.clear();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message could not be sent.')),
        );
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuthService.uid!;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('messages')
          .where('participants', arrayContains: uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Messages unavailable',
            message: 'Could not load your messages. Try again later.',
          );
        }
        final docs = snap.data?.docs ?? const [];
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No messages yet',
            message:
                'Messages from pet owners who book with you will '
                'appear here.',
          );
        }
        final msgs = docs.map((d) => d.data()).toList()
          ..sort(
            (a, b) => '${a['createdAtIso'] ?? ''}'.compareTo(
              '${b['createdAtIso'] ?? ''}',
            ),
          );
        // Reply target: the most recent other participant.
        for (final m in msgs.reversed) {
          final parts = (m['participants'] as List?) ?? const [];
          for (final p in parts) {
            if ('$p' != uid) _threadOtherUid = '$p';
          }
          if (_threadOtherUid != null) break;
        }
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                children: [
                  for (final m in msgs)
                    _bubble(
                      m['senderUid'] == uid ? 'You' : 'Pet owner',
                      '${m['text'] ?? ''}',
                      mine: m['senderUid'] == uid,
                    ),
                ],
              ),
            ),
            _composer(onSend: _sending ? null : _sendReal),
          ],
        );
      },
    );
  }

  Widget _bubble(String from, String text, {bool mine = false}) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxWidth: 320),
      decoration: BoxDecoration(
        color: mine ? BColors.burgundy : BColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            from,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: mine ? Colors.white70 : BColors.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            text,
            style: TextStyle(color: mine ? Colors.white : BColors.ink),
          ),
        ],
      ),
    ),
  );

  Widget _composer({required VoidCallback? onSend}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: _input,
            decoration: InputDecoration(
              hintText: 'Write a reply…',
              filled: true,
              fillColor: BColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: BColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: BColors.border),
              ),
            ),
            onSubmitted: (_) => onSend?.call(),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Send message',
          style: IconButton.styleFrom(backgroundColor: BColors.burgundy),
          onPressed: onSend,
          icon: const Icon(Icons.send_rounded),
        ),
      ],
    ),
  );
}

class _DoctorProfileForm extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> initial;
  final ValueChanged<Map<String, dynamic>> onSaved;
  final bool embedded;
  const _DoctorProfileForm({
    required this.uid,
    required this.initial,
    required this.onSaved,
    this.embedded = false,
  });
  @override
  State<_DoctorProfileForm> createState() => _DoctorProfileFormState();
}

class _DoctorProfileFormState extends State<_DoctorProfileForm> {
  late final _name = TextEditingController(
    text: '${widget.initial['displayName'] ?? ''}',
  );
  late final _clinic = TextEditingController(
    text: '${widget.initial['clinic'] ?? ''}',
  );
  late final _specialization = TextEditingController(
    text: '${widget.initial['specialization'] ?? ''}',
  );
  late final _fee = TextEditingController(
    text: '${widget.initial['fee'] ?? ''}',
  );
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _clinic.dispose();
    _specialization.dispose();
    _fee.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final data = <String, dynamic>{
      'displayName': _name.text.trim(),
      'clinic': _clinic.text.trim(),
      'specialization': _specialization.text.trim(),
      'fee': _fee.text.trim(),
      'role': 'doctor',
    };
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .set(data, SetOptions(merge: true));
      // Public directory entry mirrors the profile (verification is
      // admin-controlled and not touched here).
      await FirebaseFirestore.instance
          .collection('doctors')
          .doc(widget.uid)
          .set({
            'name': _name.text.trim(),
            'clinic': _clinic.text.trim(),
            'specialization': _specialization.text.trim(),
            'fee': _fee.text.trim(),
          }, SetOptions(merge: true));
      widget.onSaved({...widget.initial, ...data});
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile saved.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile could not be saved.')),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration dec(String label) => InputDecoration(
      labelText: label,
      filled: true,
      fillColor: BColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BColors.border),
      ),
    );
    final children = <Widget>[
      const Text(
        'Doctor profile',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      Text(
        'Role: doctor · ${FirebaseAuthService.email}',
        style: const TextStyle(color: BColors.muted),
      ),
      const SizedBox(height: 18),
      TextField(controller: _name, decoration: dec('Display name')),
      const SizedBox(height: 12),
      TextField(controller: _clinic, decoration: dec('Clinic')),
      const SizedBox(height: 12),
      TextField(controller: _specialization, decoration: dec('Specialisation')),
      const SizedBox(height: 12),
      TextField(controller: _fee, decoration: dec('Fee (e.g. Rs 2,500)')),
      const SizedBox(height: 20),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: BColors.burgundy,
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save profile'),
      ),
    ];
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: children,
    );
  }
}

/// Average rating from real reviews tied to completed appointments.
class _ReviewsSummary extends StatelessWidget {
  final bool isDoctor;
  final String? uid;
  const _ReviewsSummary({required this.isDoctor, required this.uid});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Slice5Store.version,
      builder: (context, _, _) {
        final reviews = Slice5Store.ofKind(Slice5Kind.review)
            .where((r) => r['doctorId'] == uid && r['sample'] != true)
            .toList();
        final avg = ReviewLogic.average(reviews);
        return Card(
          color: BColors.surface,
          child: ListTile(
            leading: const Icon(Icons.star_rounded, color: BColors.star),
            title: Text(
              avg == null
                  ? 'No reviews yet'
                  : '${avg.toStringAsFixed(1)} stars - ${reviews.length} review(s)',
            ),
            subtitle: const Text(
              'Reviews come from owners after completed appointments.',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReviewsScreen()),
            ),
          ),
        );
      },
    );
  }
}
