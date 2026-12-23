import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/registered_doctor.dart';
import '../services/doctor_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import 'booking_screen.dart';
import '../services/doctor_workspace_service.dart';
import '../services/slice5_store.dart';
import 'doctor_workspace_tabs.dart';
import 'slice5_clinical.dart';
import 'slice5_screens.dart' show ReviewsScreen;
import '../design_system/design_system.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/doctor_photo_editor.dart';
import '../widgets/logout_button.dart';
import '../widgets/statistics_panel.dart';
import '../widgets/vetaware_brand_mark.dart';

/// Doctor workspace, Instagram-style 5-item pill nav:
/// Home / Dates / Visits / Chats / Profile (availability lives in
/// Profile). Cases is a section inside Home; Recheck (follow-ups)
/// and Records (clinical) are sections inside Visits.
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
  /// 0 Home, 1 Dates, 2 Visits, 3 Chats, 4 Profile.
  int _tab = 0;

  /// Home sections: 0 Overview, 1 Cases.
  int _homeSection = 0;

  /// Visits sections: 0 Visits, 1 Recheck, 2 Records.
  int _visitsSection = 0;

  void _go(int tab, {int? homeSection, int? visitsSection}) => setState(() {
    _tab = tab;
    if (homeSection != null) _homeSection = homeSection;
    if (visitsSection != null) _visitsSection = visitsSection;
  });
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
    if (_checkingRole || !_isDoctor) {
      return Scaffold(
        backgroundColor: context.palette.pastelBackground,
        appBar: AppBar(
          backgroundColor: context.palette.pastelBackground,
          title: const Text('Doctor dashboard'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        body: SafeArea(
          child: _checkingRole ? const SkeletonList(count: 3) : _locked(),
        ),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('appointments')
          .where('doctorId', isEqualTo: _uid)
          .snapshots(),
      builder: (context, snap) {
        final cases = <Map<String, dynamic>>[
          if (snap.hasData)
            for (final d in snap.data!.docs) {...d.data(), 'id': d.id},
        ]..sort((a, b) => '${a['dateIso']}'.compareTo('${b['dateIso']}'));
        int count(String status) =>
            cases.where((c) => c['status'] == status).length;
        return Scaffold(
          backgroundColor: context.palette.pastelBackground,
          // Pill floats over content except on Chats, where it must
          // not cover the message composer.
          extendBody: _tab != 3,
          // Home carries the pastel reference header (circle actions +
          // italic welcome, same as owner home); other tabs keep an
          // app bar so their titles and back action stay put.
          appBar: _tab == 0
              ? null
              : AppBar(
                  backgroundColor: context.palette.pastelBackground,
                  title: Text(switch (_tab) {
                    1 => 'Dates',
                    2 => 'Visits',
                    3 => 'Chats',
                    _ => 'Profile',
                  }),
                  leading: IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
          body: SafeArea(
            bottom: false,
            child: _body(
              cases,
              note: snap.hasError
                  ? 'Could not load appointments from the cloud.'
                  : null,
            ),
          ),
          bottomNavigationBar: FloatingBottomNavigation(
            currentIndex: _tab,
            onTabSelected: (i) => setState(() => _tab = i),
            items: [
              for (var i = 0; i < BottomNavBar.doctorItems.length; i++)
                switch (i) {
                  // Real, actionable counts only: new requests on
                  // Home, confirmed visits waiting on Visits.
                  0 => BottomNavBar.doctorItems[i].copyWith(
                    badgeCount: count('requested'),
                  ),
                  2 => BottomNavBar.doctorItems[i].copyWith(
                    badgeCount: count('confirmed'),
                  ),
                  _ => BottomNavBar.doctorItems[i],
                },
            ],
          ),
        );
      },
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
            color: BColors.ink,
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
                0 => _homeTab(cases),
                1 => _scheduleTab(cases),
                2 => _visitsTab(cases),
                3 => const _MessagesTab(),
                _ => _profileTab(),
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Home: Overview + Cases sections. The Overview/Cases selector is
  /// part of each section's composition (below the mint overview on
  /// Overview, at the top on Cases), mirroring owner home.
  Widget _homeTab(List<Map<String, dynamic>> cases) {
    return FadeSlideSwitcher(
      child: KeyedSubtree(
        key: ValueKey(_homeSection),
        child: _homeSection == 0 ? _dashboardTab(cases) : _casesTab(cases),
      ),
    );
  }

  /// Visits: consultations + Recheck (follow-ups) + Records
  /// (clinical) sections.
  Widget _visitsTab(List<Map<String, dynamic>> cases) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: SectionPillTabs(
            labels: const ['Visits', 'Recheck', 'Records'],
            currentIndex: _visitsSection,
            onSelected: (i) => setState(() => _visitsSection = i),
          ),
        ),
        Expanded(
          child: FadeSlideSwitcher(
            child: KeyedSubtree(
              key: ValueKey(_visitsSection),
              child: switch (_visitsSection) {
                0 => ConsultationsTab(
                  sampleMode: false,
                  doctorUid: _uid,
                  cases: cases,
                  onOpenCases: () => _go(0, homeSection: 1),
                  onConsultCompleted: (consult) async {
                    final linked = cases
                        .where((c) => c['id'] == consult['appointmentId'])
                        .firstOrNull;
                    if (linked != null && linked['status'] == 'confirmed') {
                      await _setStatus(linked, 'completed', notify: false);
                    }
                  },
                ),
                1 => FollowUpsTab(
                  sampleMode: false,
                  doctorUid: _uid,
                  cases: cases,
                ),
                _ => const DoctorClinicalTab(sampleMode: false),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _dashboardTab(List<Map<String, dynamic>> cases) {
    final name = FirebaseAuthService.displayName.trim().isNotEmpty
        ? FirebaseAuthService.displayName.trim()
        : '${_profile['displayName'] ?? ''}'.trim();
    return DoctorHomeComposition(
      cases: cases,
      doctorName: name,
      availabilitySummary: DoctorAvailability.fromMap(_profile['availability'])
          .summary,
      homeSection: _homeSection,
      onSection: (i) => setState(() => _homeSection = i),
      onGo: _go,
      actionsFor: _actionsFor,
      reviewsSummary: _ReviewsSummary(isDoctor: _isDoctor, uid: _uid),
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
    final selector = Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: SegmentedTimeSelector(
        labels: const ['Overview', 'Cases'],
        selectedIndex: _homeSection,
        onSelected: (i) => setState(() => _homeSection = i),
      ),
    );
    if (cases.isEmpty) {
      return Column(
        children: [
          selector,
          Expanded(
            child: EmptyState(
              icon: Icons.folder_open_rounded,
              title: 'No cases yet',
              message:
                  'Appointment requests assigned to you will appear here. '
                  'You can still document visits in Visits → Records (SOAP '
                  'notes, prescriptions, lab requests).',
              actionLabel: 'Open Records',
              onAction: () => _go(2, visitsSection: 2),
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
      children: [
        SegmentedTimeSelector(
          labels: const ['Overview', 'Cases'],
          selectedIndex: _homeSection,
          onSelected: (i) => setState(() => _homeSection = i),
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 20),
        const LogoutCard(),
      ],
    );
  }
}

/// Populated doctor-home composition (pure presentation): the same
/// pastel structure as owner home, fed by the live appointments stream
/// in [DoctorDashboardScreen]. Extracted so populated rendering can be
/// verified in widget tests without faking a doctor session; it reads
/// no auth/Firestore itself and every action is a caller callback.
class DoctorHomeComposition extends StatelessWidget {
  final List<Map<String, dynamic>> cases;
  final String doctorName;
  final String availabilitySummary;
  final int homeSection;
  final ValueChanged<int> onSection;
  final void Function(int tab, {int? homeSection, int? visitsSection}) onGo;
  final List<Widget> Function(Map<String, dynamic>) actionsFor;
  final Widget reviewsSummary;
  const DoctorHomeComposition({
    super.key,
    required this.cases,
    required this.doctorName,
    required this.availabilitySummary,
    required this.homeSection,
    required this.onSection,
    required this.onGo,
    required this.actionsFor,
    required this.reviewsSummary,
  });

  /// Doctor home in the same pastel composition as owner home: circle
  /// actions, italic welcome, black pill + case carousel, mint
  /// practice overview, segmented selector, pastel quick actions and
  /// category rows. Every count comes from the live appointments
  /// stream; empty queues say so instead of showing invented metrics.
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = DateTime.now();
    final todayIso =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    int count(String status) =>
        cases.where((c) => c['status'] == status).length;
    final todays = cases.where((c) => c['dateIso'] == todayIso).length;
    final requested = count('requested');
    final confirmed = count('confirmed');
    final completed = count('completed');
    final name = doctorName;
    final upcoming = cases
        .where((c) => c['status'] == 'requested' || c['status'] == 'confirmed')
        .take(6)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 120),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleActionButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 10),
                  const Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: VetAwareLogoLockup(size: 40),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const LogoutCircleButton(),
                  const SizedBox(width: 8),
                  ProfileAvatarButton(displayName: name, onTap: () => onGo(4)),
                ],
              ),
              const SizedBox(height: 22),
              ItalicWelcome(
                greeting: 'Welcome back!',
                name: name.isEmpty ? 'Doctor' : name,
              ),
              const SizedBox(height: 8),
              Text(
                cases.isEmpty
                    ? 'Your appointment queue is empty'
                    : '${cases.length} ${cases.length == 1 ? 'case' : 'cases'} · '
                          '$requested awaiting confirmation',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.muted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 0),
              const PastelSectionTitle(title: 'Statistic'),
              const SizedBox(height: 12),
              StatisticsPanel(
                activityLabel: 'Appointment activity',
                categoryTitle: "Today's Practice by Category",
                categories: const [
                  StatisticCategory('Requested', StatisticsPanel.lavender),
                  StatisticCategory('Confirmed', StatisticsPanel.mint),
                  StatisticCategory('Completed', StatisticsPanel.blue),
                  StatisticCategory('Cancelled', StatisticsPanel.yellow),
                ],
                events: [
                  for (final c in cases)
                    if (DateTime.tryParse('${c['dateIso'] ?? ''}') != null)
                      StatisticEvent(
                        DateTime.parse('${c['dateIso']}'),
                        switch ('${c['status'] ?? 'requested'}') {
                          'confirmed' => 'Confirmed',
                          'completed' => 'Completed',
                          'cancelled' || 'declined' => 'Cancelled',
                          _ => 'Requested',
                        },
                      ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _caseCarousel(context, upcoming, requested),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PastelSectionTitle(title: 'Practice Overview'),
              const SizedBox(height: 12),
              WellnessOverviewCard(
                title: 'Appointment queue',
                headline: todays > 0
                    ? '$todays ${todays == 1 ? 'visit' : 'visits'} today'
                    : requested > 0
                    ? '$requested awaiting confirmation'
                    : 'No visits today',
                detail: cases.isEmpty
                    ? 'When pet owners book with you, requests land here '
                          'for confirmation. Complete your profile and '
                          'upload credentials so owners can find you.'
                    : '$confirmed confirmed · $completed completed. '
                          'Tap Cases below to confirm or decline requests.',
                stats: [
                  WellnessStat(
                    icon: Icons.today_rounded,
                    value: '$todays',
                    label: 'Today',
                  ),
                  WellnessStat(
                    icon: Icons.hourglass_top_rounded,
                    value: '$requested',
                    label: 'Requested',
                  ),
                  WellnessStat(
                    icon: Icons.event_available_rounded,
                    value: '$confirmed',
                    label: 'Confirmed',
                  ),
                ],
                progress: cases.isEmpty ? null : completed / cases.length,
                progressLabel: cases.isEmpty
                    ? null
                    : '$completed of ${cases.length} '
                          '${cases.length == 1 ? 'case' : 'cases'} completed',
              ),
              const SizedBox(height: 14),
              SegmentedTimeSelector(
                labels: const ['Overview', 'Cases'],
                selectedIndex: homeSection,
                onSelected: onSection,
              ),
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'Quick actions'),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: PastelActionCard(
                        title: 'Consultations',
                        subtitle: 'Start, run and complete visits from confirmed cases',
                        icon: Icons.medical_services_rounded,
                        color: p.pastelLavender,
                        onTap: () => onGo(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PastelActionCard(
                        title: 'Follow-ups',
                        subtitle: 'Rechecks: overdue, due today, upcoming',
                        icon: Icons.event_repeat_rounded,
                        color: p.pastelYellow,
                        onTap: () => onGo(2, visitsSection: 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: PastelActionCard(
                        title: 'Availability',
                        subtitle: availabilitySummary,
                        icon: Icons.schedule_rounded,
                        color: p.pastelBlue,
                        onTap: () => onGo(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PastelActionCard(
                        title: 'Records',
                        subtitle: 'SOAP notes, prescriptions, lab requests',
                        icon: Icons.folder_open_rounded,
                        color: p.pastelMint,
                        onTap: () => onGo(2, visitsSection: 2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'How can I help?'),
              const SizedBox(height: 12),
              HealthCategoryRow(
                title: 'Cases',
                subtitle: requested > 0
                    ? '$requested awaiting your confirmation'
                    : 'No requests waiting',
                icon: Icons.folder_open_rounded,
                color: p.pastelLavender,
                onTap: () => onGo(0, homeSection: 1),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Dates',
                subtitle: todays > 0
                    ? '$todays ${todays == 1 ? 'visit' : 'visits'} today'
                    : 'Nothing scheduled today',
                icon: Icons.calendar_month_rounded,
                color: p.pastelMint,
                onTap: () => onGo(1),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Chats',
                subtitle: 'Messages from pet owners',
                icon: Icons.chat_bubble_rounded,
                color: p.pastelBlue,
                onTap: () => onGo(3),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Profile & credentials',
                subtitle: 'Photo, clinic, fee and verification documents',
                icon: Icons.person_rounded,
                color: p.pastelYellow,
                onTap: () => onGo(4),
              ),
              const SizedBox(height: 10),
              HealthCategoryRow(
                title: 'Statistics',
                subtitle: 'Visits and clinical records over time',
                icon: Icons.bar_chart_rounded,
                color: p.pastelBlue,
                onTap: () => Navigator.of(context).pushNamed('/statistics'),
              ),
              const SizedBox(height: 16),
              reviewsSummary,
              const SizedBox(height: 26),
              const PastelSectionTitle(title: 'Next up'),
              const SizedBox(height: 12),
              if (cases.isEmpty)
                EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'No appointments yet',
                  message:
                      'When pet owners book with you, requests land here '
                      'for confirmation. Complete your profile and upload '
                      'your credentials so owners can find and book you.',
                  actionLabel: 'Complete profile & credentials',
                  onAction: () => onGo(4),
                )
              else
                for (final c in cases.take(3)) ...[
                  ScrollReveal(
                    child: AppointmentCard(
                      appointment: c,
                      actions: actionsFor(c),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ],
    );
  }

  /// Black "Cases" pill leading a carousel of upcoming patient chips,
  /// mirroring the owner pet carousel.
  Widget _caseCarousel(
    BuildContext context,
    List<Map<String, dynamic>> upcoming,
    int requested,
  ) {
    final p = context.palette;
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: upcoming.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return BlackPillButton(
              label: requested > 0 ? 'Cases · $requested new' : 'Cases',
              icon: Icons.folder_open_rounded,
              onTap: () => onGo(0, homeSection: 1),
            );
          }
          final c = upcoming[i - 1];
          final petName = '${c['petName'] ?? 'Pet'}';
          return Semantics(
            button: true,
            label: 'Open cases for $petName',
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onGo(0, homeSection: 1),
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border.withValues(alpha: 0.55)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: i.isOdd ? p.pastelLavender : p.pastelYellow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.pets_rounded, size: 19, color: p.ink),
                    ),
                    const SizedBox(width: 9),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            petName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${c['dateIso'] ?? ''} · ${c['status'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.muted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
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
        color: mine ? BColors.ink : BColors.surface,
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
          style: IconButton.styleFrom(backgroundColor: BColors.ink),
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
      // Own profile photo: compressed base64 on doctors/{uid}
      // (zero-paid pet-photo pattern). Streamed so a just-uploaded
      // photo — and the verified seal — reflect immediately.
      StreamBuilder<RegisteredDoctor?>(
        stream: DoctorRepository.watchOwn(),
        builder: (context, snap) {
          final own =
              snap.data ??
              RegisteredDoctor(
                id: widget.uid,
                name: _name.text.trim().isEmpty
                    ? 'VetAware doctor'
                    : _name.text.trim(),
              );
          return DoctorPhotoEditor(doctor: own);
        },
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
