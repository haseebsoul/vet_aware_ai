import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/registered_doctor.dart';
import '../models/pet.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';

/// Appointment booking for a doctor registered on VetAware: pick a
/// date (next 14 days), a time slot and a pet, add a reason, then save
/// the request — Firestore `appointments` (addressed to the doctor's
/// uid) when signed in, otherwise on-device until sign-in. Public
/// directory profiles cannot be booked; they have no account.
class BookAppointmentScreen extends StatefulWidget {
  final RegisteredDoctor doctor;
  const BookAppointmentScreen({super.key, required this.doctor});
  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  static const _slots = [
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '1:00 PM',
    '2:00 PM',
    '3:00 PM',
    '4:00 PM',
    '5:00 PM',
  ];

  late final List<DateTime> _days;
  late DateTime _day;
  String? _slot;
  List<Pet> _myPets = [];
  Pet? _selectedPet;
  bool _loadingPets = true;
  bool _saving = false;
  final _petName = TextEditingController();
  final _reason = TextEditingController();
  String _manualSpecies = 'Dog';

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _days = List.generate(
      14,
      (i) => DateTime(today.year, today.month, today.day + i + 1),
    );
    _day = _days.first;
    _loadPets();
  }

  Future<void> _loadPets() async {
    if (FirebaseAuthService.isSignedIn) {
      try {
        _myPets = await PetRepository.instance.getPetsOnce();
        if (_myPets.isNotEmpty) _selectedPet = _myPets.first;
      } catch (_) {
        _myPets = [];
      }
    }
    if (mounted) setState(() => _loadingPets = false);
  }

  @override
  void dispose() {
    _petName.dispose();
    _reason.dispose();
    super.dispose();
  }

  String get _petLabel => _selectedPet?.name ?? _petName.text.trim();

  Future<void> _book() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_slot == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please choose a time slot.')),
      );
      return;
    }
    if (_petLabel.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please select or enter your pet\'s name.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final id = 'appt-${now.millisecondsSinceEpoch.toRadixString(36)}';
    final dateIso =
        '${_day.year}-${_day.month.toString().padLeft(2, '0')}-'
        '${_day.day.toString().padLeft(2, '0')}';
    final uid = FirebaseAuthService.uid;
    final record = <String, dynamic>{
      'id': id,
      'ownerUid': uid ?? 'guest',
      'doctorId': widget.doctor.id,
      'doctorName': widget.doctor.name,
      'clinic': widget.doctor.clinic,
      'isSampleDoctor': false,
      'dateIso': dateIso,
      'slot': _slot,
      'petId': _selectedPet?.id,
      'petName': _petLabel,
      'petSpecies': _selectedPet?.species ?? _manualSpecies,
      'reason': _reason.text.trim(),
      'status': 'requested',
      'createdAtIso': now.toUtc().toIso8601String(),
    };
    var where = 'on this device';
    if (uid != null) {
      try {
        await FirebaseFirestore.instance.collection('appointments').doc(id).set(
          {...record, 'createdAt': FieldValue.serverTimestamp()},
        );
        where = 'to your account';
      } catch (_) {
        where = 'on this device (cloud save failed)';
      }
    }
    await LocalStore.addLocalAppointment(record);
    if (!mounted) return;
    setState(() => _saving = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.event_available_rounded,
          color: Color(0xFF2F6B5E),
          size: 44,
        ),
        title: const Text('Appointment requested'),
        content: Text(
          '${widget.doctor.name}\n'
          '$dateIso · $_slot · for $_petLabel\n\n'
          'Your request was saved $where. '
          '${where == 'to your account' ? 'The doctor confirms or declines it from their VetAware dashboard.' : 'The doctor cannot see it yet — sign in and book again so the request reaches them.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Color(0xFF171717)),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const MyAppointmentsScreen(),
                ),
              );
            },
            child: const Text('My appointments'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('Book appointment'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Color(0xFFDCD1ED),
                    child: Text(
                      widget.doctor.initials,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF171717),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.doctor.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${widget.doctor.specialization} · '
                          '${widget.doctor.clinic}',
                          style: const TextStyle(color: Color(0xFF76716C)),
                        ),
                        const SizedBox(height: 4),
                        StatusBadge(
                          label: widget.doctor.statusLabel.toUpperCase(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _Heading('Choose a date'),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final d in _days)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          '${weekdays[d.weekday - 1]} ${d.day} '
                          '${months[d.month - 1]}',
                        ),
                        selected: d == _day,
                        selectedColor: Color(0xFF171717),
                        backgroundColor: Color(0xFFEDE9E3),
                        side: const BorderSide(color: Color(0xFFE2DED8)),
                        labelStyle: TextStyle(
                          color: d == _day ? Colors.white : Color(0xFF282828),
                          fontWeight: FontWeight.w700,
                        ),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _day = d),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _Heading('Choose a time'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in _slots)
                  FilterPill(
                    label: s,
                    selected: _slot == s,
                    onTap: () => setState(() => _slot = s),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const _Heading('Which pet?'),
            const SizedBox(height: 10),
            if (_loadingPets)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF171717)),
                ),
              )
            else if (_myPets.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _myPets)
                    FilterPill(
                      label: '${p.name} (${p.species})',
                      selected:
                          _selectedPet != null && _selectedPet!.id == p.id,
                      onTap: () => setState(() => _selectedPet = p),
                    ),
                ],
              )
            else ...[
              Text(
                FirebaseAuthService.isSignedIn
                    ? 'No saved pets yet — enter your pet below.'
                    : 'Sign in to pick from your saved pets, or enter '
                          'your pet below.',
                style: const TextStyle(color: Color(0xFF76716C)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _petName,
                onChanged: (_) => setState(() {}),
                decoration: _dec('Pet name', Icons.pets_rounded),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final s in Pet.speciesOptions)
                      FilterPill(
                        label: s,
                        selected: _manualSpecies == s,
                        onTap: () => setState(() => _manualSpecies = s),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            const _Heading('Reason for visit (optional)'),
            const SizedBox(height: 10),
            TextField(
              controller: _reason,
              maxLines: 3,
              decoration: _dec(
                'e.g. annual vaccination, itchy skin…',
                Icons.notes_rounded,
              ),
            ),
            const SizedBox(height: 16),
            const StatusBanner(
              text:
                  'This sends an appointment request to the doctor on '
                  'VetAware. It is confirmed only when they accept it.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Color(0xFF171717),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: _saving ? null : _book,
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text(
                _saving ? 'Saving request…' : 'Confirm appointment request',
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: Color(0xFFE2DED8)),
    ),
  );
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: Color(0xFF282828),
    ),
  );
}

/// Shared appointment card (owner view and doctor view).
class AppointmentCard extends StatelessWidget {
  final Map<String, dynamic> appointment;
  final List<Widget> actions;
  const AppointmentCard({
    super.key,
    required this.appointment,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFE2DED8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${a['doctorName'] ?? 'Doctor'}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${a['dateIso']} · ${a['slot']} · for ${a['petName']} '
            '(${a['petSpecies']})',
            style: const TextStyle(color: Color(0xFF76716C)),
          ),
          if ('${a['reason'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${a['reason']}'),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Chip(
                label: Text('${a['status'] ?? 'requested'}'),
                backgroundColor: a['status'] == 'cancelled'
                    ? Color(0xFFF8E5A5)
                    : Color(0xFFC8DFDC),
                side: BorderSide.none,
              ),
              const Spacer(),
              ...actions,
            ],
          ),
        ],
      ),
    );
  }
}

/// The signed-in user's appointment requests (Firestore `appointments`
/// where ownerUid == uid) merged with the on-device cache.
class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});
  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
  }

  Future<void> _cancel(Map<String, dynamic> a) async {
    final uid = FirebaseAuthService.uid;
    if (uid != null && a['ownerUid'] == uid) {
      try {
        await FirebaseFirestore.instance
            .collection('appointments')
            .doc('${a['id']}')
            .update({'status': 'cancelled'});
      } on FirebaseException catch (e) {
        // not-found = local-only record (cloud save failed at booking);
        // cancelling it locally below is correct. Anything else means
        // the cloud appointment is NOT cancelled — say so instead of
        // showing false success and diverging local/cloud status.
        if (e.code != 'not-found') {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not cancel — check your connection and retry.',
                ),
              ),
            );
          }
          return;
        }
      }
    }
    await LocalStore.updateLocalAppointmentStatus('${a['id']}', 'cancelled');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment request cancelled.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuthService.uid;
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('My appointments'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            if (uid == null) return _list(LocalStore.localAppointments);
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('appointments')
                  .where('ownerUid', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snap) {
                final merged = <String, Map<String, dynamic>>{};
                for (final a in LocalStore.localAppointments) {
                  merged['${a['id']}'] = a;
                }
                if (snap.hasData) {
                  for (final d in snap.data!.docs) {
                    merged[d.id] = {...d.data(), 'id': d.id};
                  }
                }
                final list = merged.values.toList()
                  ..sort(
                    (a, b) => '${a['dateIso']}'.compareTo('${b['dateIso']}'),
                  );
                return _list(
                  list,
                  note: snap.hasError
                      ? 'Could not load cloud appointments — showing '
                            'requests saved on this device.'
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> appts, {String? note}) {
    if (appts.isEmpty) {
      return EmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'No appointments yet',
        message:
            'Book a doctor registered on VetAware and your request '
            'will appear here.',
        actionLabel: 'Back to doctors',
        onAction: () => Navigator.maybePop(context),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        if (note != null) ...[
          StatusBanner(text: note),
          const SizedBox(height: 14),
        ],
        for (final a in appts) ...[
          AppointmentCard(
            appointment: a,
            actions: [
              // Rules allow owner-cancel only from requested/confirmed;
              // offering it for completed/cancelled always failed.
              if (a['status'] == 'requested' || a['status'] == 'confirmed')
                TextButton(
                  onPressed: () => _cancel(a),
                  child: const Text('Cancel request'),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
