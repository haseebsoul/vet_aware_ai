import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/pet.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';
import '../services/slice5_store.dart';
import '../widgets/statistics_panel.dart';

/// Statistics for both roles, counted only from real dated records:
///
/// * Owner — their appointments (Firestore `appointments` where
///   `ownerUid == uid`, merged with the on-device cache), their pets
///   (`users/{uid}/pets`), vaccination record dates on those pets, and
///   medication doses logged in the medication tracker.
/// * Doctor — appointments addressed to them (`doctorId == uid`) and
///   their own clinical records (SOAP notes, prescriptions, lab
///   requests) from [Slice5Store].
///
/// Nothing is estimated or invented: a period with no records shows
/// honest zeroes and an empty-state message. The chart always shows
/// seven bars (reference design): last 7 days / this week Mon–Sun /
/// 7 blocks of this month / last 7 months, with the current bucket in
/// mint and a Day/Week/Month/Year black-pill segmented control.
class StatisticsScreen extends StatefulWidget {
  /// Test seams; all null in production.
  final String? roleOverride;
  final List<Pet>? initialPets;
  final List<Map<String, dynamic>>? initialAppointments;
  final List<Map<String, dynamic>>? initialHealthLogs;
  final DateTime? nowOverride;

  const StatisticsScreen({
    super.key,
    this.roleOverride,
    this.initialPets,
    this.initialAppointments,
    this.initialHealthLogs,
    this.nowOverride,
  });

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

/// One dated real record, tagged with its category.
class _Event {
  final DateTime date;
  final String category;
  const _Event(this.date, this.category);
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<String> _role;

  static const _bg = Color(0xFFF4F3F0);
  static const _lavender = Color(0xFFDCD1ED);
  static const _mint = Color(0xFFC8DFDC);
  static const _yellow = Color(0xFFF8E5A5);
  static const _blue = Color(0xFFB9C6E3);
  static const _charcoal = Color(0xFF282828);
  static const _black = Color(0xFF171717);
  static const _muted = Color(0xFF76716C);

  DateTime get _now => widget.nowOverride ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _role = _loadRole();
    if (widget.initialAppointments == null) LocalStore.ensureLoaded();
    if (widget.initialHealthLogs == null) Slice5Store.ensureLoaded();
  }

  Future<String> _loadRole() async =>
      widget.roleOverride ?? await FirebaseAuthService.fetchRoleValue();

  void _refresh() {
    setState(() => _role = _loadRole());
    LocalStore.ensureLoaded();
    Slice5Store.ensureLoaded(refreshRemote: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _charcoal,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Statistic',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: Navigator.of(context).canPop()
            ? Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Center(
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Back',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _charcoal,
                        size: 20,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                ),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PopupMenuButton<String>(
              tooltip: 'More',
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              icon: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.more_horiz_rounded, color: _charcoal),
              ),
              onSelected: (value) {
                if (value == 'refresh') _refresh();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'refresh', child: Text('Refresh')),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<String>(
          future: _role,
          builder: (context, roleSnap) {
            if (!roleSnap.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _black),
              );
            }
            final isDoctor = roleSnap.data == 'doctor';
            return _withPets(
              isDoctor,
              (pets, petsNote) => _withAppointments(
                isDoctor,
                (appointments, apptNote) => ValueListenableBuilder<int>(
                  valueListenable: Slice5Store.version,
                  builder: (context, _, _) => _content(
                    isDoctor: isDoctor,
                    pets: pets,
                    appointments: appointments,
                    healthLogs: _healthLogs(isDoctor),
                    notes: [?petsNote, ?apptNote],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _withPets(bool isDoctor, Widget Function(List<Pet>, String?) builder) {
    if (widget.initialPets != null) return builder(widget.initialPets!, null);
    if (FirebaseAuthService.uid == null) return builder(const [], null);
    return StreamBuilder<List<Pet>>(
      stream: PetRepository.instance.watchPets(),
      builder: (context, snap) => builder(
        snap.data ?? const [],
        snap.hasError
            ? 'Could not load your pets — pet records are not counted below.'
            : null,
      ),
    );
  }

  Widget _withAppointments(
    bool isDoctor,
    Widget Function(List<Map<String, dynamic>>, String?) builder,
  ) {
    if (widget.initialAppointments != null) {
      return builder(widget.initialAppointments!, null);
    }
    final uid = FirebaseAuthService.uid;
    return ValueListenableBuilder<int>(
      valueListenable: LocalStore.version,
      builder: (context, _, _) {
        final local = isDoctor
            ? const <Map<String, dynamic>>[]
            : LocalStore.localAppointments;
        if (uid == null) return builder(local, null);
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('appointments')
              .where(isDoctor ? 'doctorId' : 'ownerUid', isEqualTo: uid)
              .snapshots(),
          builder: (context, snap) {
            final merged = <String, Map<String, dynamic>>{
              for (final a in local) '${a['id']}': a,
            };
            if (snap.hasData) {
              for (final d in snap.data!.docs) {
                merged[d.id] = {...d.data(), 'id': d.id};
              }
            }
            return builder(
              merged.values.toList(),
              snap.hasError
                  ? 'Could not load cloud appointments — showing records '
                        'saved on this device.'
                  : null,
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _healthLogs(bool isDoctor) {
    if (widget.initialHealthLogs != null) return widget.initialHealthLogs!;
    if (FirebaseAuthService.uid == null) return const [];
    final kinds = isDoctor
        ? const [
            Slice5Kind.soapNote,
            Slice5Kind.prescription,
            Slice5Kind.labRequest,
          ]
        : const [Slice5Kind.medication];
    return [
      for (final kind in kinds)
        ...Slice5Store.visibleOfKind(kind, sampleMode: false),
    ];
  }

  // ---- counting -------------------------------------------------------

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    final parsed = DateTime.tryParse('$value');
    if (parsed != null) return parsed;
    try {
      final dynamic v = value;
      final result = v.toDate(); // Firestore Timestamp
      if (result is DateTime) return result;
    } catch (_) {}
    return null;
  }

  List<_Event> _events(
    bool isDoctor,
    List<Pet> pets,
    List<Map<String, dynamic>> appointments,
    List<Map<String, dynamic>> healthLogs,
  ) {
    final events = <_Event>[];
    for (final a in appointments) {
      final date = _parseDate(a['dateIso']) ?? _parseDate(a['createdAtIso']);
      if (date != null) events.add(_Event(date, 'Appointments'));
    }
    if (isDoctor) {
      for (final r in healthLogs) {
        final date = _parseDate(r['createdAtIso']);
        if (date == null) continue;
        events.add(
          _Event(date, switch (r['kind']) {
            Slice5Kind.prescription => 'Prescriptions',
            Slice5Kind.labRequest => 'Lab requests',
            _ => 'Clinical notes',
          }),
        );
      }
    } else {
      for (final pet in pets) {
        if (pet.createdAt != null) {
          events.add(_Event(pet.createdAt!, 'Pets added'));
        }
        for (final record in pet.vaccinationRecords) {
          if (record.date != null) {
            events.add(_Event(record.date!, 'Vaccinations'));
          }
        }
      }
      for (final med in healthLogs) {
        final log = med['takenLog'];
        if (log is List) {
          for (final entry in log) {
            // takenLog entries are 'yyyy-MM-dd#slotIndex'.
            final date = DateTime.tryParse('$entry'.split('#').first);
            if (date != null) events.add(_Event(date, 'Medication doses'));
          }
        }
      }
    }
    return events;
  }

  // ---- UI -------------------------------------------------------------

  Widget _content({
    required bool isDoctor,
    required List<Pet> pets,
    required List<Map<String, dynamic>> appointments,
    required List<Map<String, dynamic>> healthLogs,
    required List<String> notes,
  }) {
    final events = _events(isDoctor, pets, appointments, healthLogs);
    final categories = isDoctor
        ? const [
            StatisticCategory('Appointments', StatisticsPanel.lavender),
            StatisticCategory('Clinical notes', StatisticsPanel.mint),
            StatisticCategory('Prescriptions', StatisticsPanel.blue),
            StatisticCategory('Lab requests', StatisticsPanel.yellow),
          ]
        : const [
            StatisticCategory('Appointments', StatisticsPanel.lavender),
            StatisticCategory('Vaccinations', StatisticsPanel.mint),
            StatisticCategory('Medication doses', StatisticsPanel.blue),
            StatisticCategory('Pets added', StatisticsPanel.yellow),
          ];
    final signedOut =
        FirebaseAuthService.uid == null &&
        widget.initialAppointments == null &&
        widget.initialPets == null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 2),
              Text(
                isDoctor
                    ? 'Counted from appointments addressed to you and your '
                          'clinical records.'
                    : 'Counted from your appointments, pets, vaccination '
                          'records and medication log.',
                style: const TextStyle(color: _muted, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              for (final note in notes) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _yellow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    note,
                    style: const TextStyle(
                      color: _charcoal,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (signedOut) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Text(
                    'Sign in to see statistics from your own records.',
                    style: TextStyle(color: _charcoal, fontSize: 14.5),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              StatisticsPanel(
                events: [
                  for (final e in events) StatisticEvent(e.date, e.category),
                ],
                categories: categories,
                activityLabel: 'Record activity',
                categoryTitle: 'Health by Category',
                nowOverride: widget.nowOverride,
              ),
              const SizedBox(height: 16),
              _summaryGrid(isDoctor, pets, appointments, healthLogs),
              const SizedBox(height: 16),
              const Text(
                'Every number above is counted from records already in '
                'VetAware, by record date. Nothing is estimated — a period '
                'with no records honestly shows zero.',
                style: TextStyle(color: _muted, fontSize: 12.5, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryGrid(
    bool isDoctor,
    List<Pet> pets,
    List<Map<String, dynamic>> appointments,
    List<Map<String, dynamic>> healthLogs,
  ) {
    final today = DateTime(_now.year, _now.month, _now.day);
    bool isUpcoming(Map<String, dynamic> a) {
      final date = _parseDate(a['dateIso']);
      final status = '${a['status'] ?? 'requested'}';
      return date != null &&
          !DateTime(date.year, date.month, date.day).isBefore(today) &&
          status != 'cancelled' &&
          status != 'completed' &&
          status != 'declined';
    }

    final cards = isDoctor
        ? <(String, int, Color)>[
            (
              'Patients seen in requests',
              appointments
                  .map((a) => '${a['petName'] ?? ''}|${a['ownerUid'] ?? ''}')
                  .where((k) => !k.startsWith('|'))
                  .toSet()
                  .length,
              _lavender,
            ),
            (
              'Upcoming appointments',
              appointments.where(isUpcoming).length,
              _mint,
            ),
            (
              'Completed appointments',
              appointments.where((a) => a['status'] == 'completed').length,
              _blue,
            ),
            ('Clinical records', healthLogs.length, _yellow),
          ]
        : <(String, int, Color)>[
            ('Pets in your care', pets.length, _lavender),
            (
              'Upcoming appointments',
              appointments.where(isUpcoming).length,
              _mint,
            ),
            (
              'Vaccinations recorded',
              pets.fold<int>(
                0,
                (total, p) => total + p.vaccinationRecords.length,
              ),
              _blue,
            ),
            (
              'Medication doses logged',
              healthLogs.fold<int>(0, (total, med) {
                final log = med['takenLog'];
                return total + (log is List ? log.length : 0);
              }),
              _yellow,
            ),
          ];
    // Taller cards on narrow screens / large text so the count and
    // two-line label never overflow (320px at 1.3x text).
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final aspect = constraints.maxWidth < 380 || textScale > 1.15
            ? 0.98
            : 1.55;
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: aspect,
          children: [
            for (final card in cards)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: card.$3,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${card.$2}',
                      maxLines: 1,
                      style: const TextStyle(
                        color: _charcoal,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      card.$1,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _charcoal,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
