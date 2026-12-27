import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Doctor workspace workflows added for the dashboard audit FAIL
/// sections: consultations, follow-ups and availability.
///
/// Real mode (signed-in user with `role: 'doctor'`):
///  - consultations -> Firestore `consultations` where doctorId == uid
///  - follow-ups    -> Firestore `followUps` where doctorId == uid
///  - availability  -> `users/{uid}.availability` mirrored to the public
///    directory doc `doctors/{uid}.availability` (+ summary text)
/// On-device mode: the same shapes are kept on-device only
/// (SharedPreferences), flagged `sample: true`, and are NEVER written
/// to Firestore — [DoctorWorkspaceService] refuses sample records.
typedef DoctorRecord = Map<String, dynamic>;

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime? parseIsoDate(Object? v) {
  final parts = '$v'.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// '10:00' (24h) -> '10:00 AM', matching booking slot labels.
String slotLabel(String hhmm) {
  final parts = hhmm.split(':');
  var h = int.tryParse(parts.first) ?? 0;
  final min = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
  final suffix = h >= 12 ? 'PM' : 'AM';
  h = h % 12;
  if (h == 0) h = 12;
  return '$h:${min.toString().padLeft(2, '0')} $suffix';
}

int _minutesOf(String hhmm) {
  final parts = hhmm.split(':');
  return (int.tryParse(parts.first) ?? 0) * 60 +
      (parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0);
}

String _hhmmOf(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

// ---------------- Availability ----------------

/// A doctor's weekly working hours. Weekday keys are ISO 1=Mon..7=Sun.
class DoctorAvailability {
  final bool acceptingBookings;
  final int slotMinutes;
  final Map<int, ({bool enabled, String start, String end})> days;
  final List<String> blockedDates;

  const DoctorAvailability({
    required this.acceptingBookings,
    required this.slotMinutes,
    required this.days,
    required this.blockedDates,
  });

  static const slotChoices = [15, 30, 45, 60];
  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  factory DoctorAvailability.defaults() => DoctorAvailability(
    acceptingBookings: true,
    slotMinutes: 60,
    days: {
      for (var d = 1; d <= 7; d++)
        d: (enabled: d <= 6, start: '10:00', end: '18:00'),
    },
    blockedDates: const [],
  );

  factory DoctorAvailability.fromMap(Object? raw) {
    final fallback = DoctorAvailability.defaults();
    if (raw is! Map) return fallback;
    final rawDays = raw['days'];
    final days = <int, ({bool enabled, String start, String end})>{};
    for (var d = 1; d <= 7; d++) {
      final entry = rawDays is Map ? rawDays['$d'] : null;
      if (entry is Map) {
        days[d] = (
          enabled: entry['enabled'] == true,
          start: '${entry['start'] ?? '10:00'}',
          end: '${entry['end'] ?? '18:00'}',
        );
      } else {
        days[d] = fallback.days[d]!;
      }
    }
    final slot = (raw['slotMinutes'] as num?)?.toInt() ?? 60;
    return DoctorAvailability(
      acceptingBookings: raw['acceptingBookings'] != false,
      slotMinutes: slotChoices.contains(slot) ? slot : 60,
      days: days,
      blockedDates: [
        for (final b in (raw['blockedDates'] as List? ?? const []))
          if (parseIsoDate(b) != null) '$b',
      ]..sort(),
    );
  }

  Map<String, dynamic> toMap() => {
    'acceptingBookings': acceptingBookings,
    'slotMinutes': slotMinutes,
    'days': {
      for (final e in days.entries)
        '${e.key}': {
          'enabled': e.value.enabled,
          'start': e.value.start,
          'end': e.value.end,
        },
    },
    'blockedDates': blockedDates,
    'updatedAtIso': DateTime.now().toUtc().toIso8601String(),
  };

  DoctorAvailability copyWith({
    bool? acceptingBookings,
    int? slotMinutes,
    Map<int, ({bool enabled, String start, String end})>? days,
    List<String>? blockedDates,
  }) => DoctorAvailability(
    acceptingBookings: acceptingBookings ?? this.acceptingBookings,
    slotMinutes: slotMinutes ?? this.slotMinutes,
    days: days ?? this.days,
    blockedDates: blockedDates ?? this.blockedDates,
  );

  String? validate() {
    if (!slotChoices.contains(slotMinutes)) {
      return 'Slot length must be one of ${slotChoices.join(', ')} minutes.';
    }
    var anyEnabled = false;
    for (var d = 1; d <= 7; d++) {
      final day = days[d]!;
      if (!day.enabled) continue;
      anyEnabled = true;
      if (_minutesOf(day.end) <= _minutesOf(day.start)) {
        return '${dayNames[d - 1]}: closing time must be after opening time.';
      }
      if (_minutesOf(day.end) - _minutesOf(day.start) < slotMinutes) {
        return '${dayNames[d - 1]}: working hours are shorter than one '
            '$slotMinutes-minute slot.';
      }
    }
    if (acceptingBookings && !anyEnabled) {
      return 'Enable at least one working day, or turn off '
          '"accepting bookings".';
    }
    return null;
  }

  bool isBlocked(DateTime date) => blockedDates.contains(isoDate(date));

  /// Bookable slot labels for [date], excluding [booked] labels.
  List<String> slotsForDate(DateTime date, {Set<String> booked = const {}}) {
    if (!acceptingBookings || isBlocked(date)) return const [];
    final day = days[date.weekday];
    if (day == null || !day.enabled) return const [];
    final slots = <String>[];
    for (
      var t = _minutesOf(day.start);
      t + slotMinutes <= _minutesOf(day.end);
      t += slotMinutes
    ) {
      final label = slotLabel(_hhmmOf(t));
      if (!booked.contains(label)) slots.add(label);
    }
    return slots;
  }

  /// Human summary for the directory/profile, e.g.
  /// 'Mon–Sat · 10:00 AM – 6:00 PM · 60-min slots'.
  String get summary {
    if (!acceptingBookings) return 'Not accepting bookings';
    final enabled = [
      for (var d = 1; d <= 7; d++)
        if (days[d]!.enabled) d,
    ];
    if (enabled.isEmpty) return 'No working days set';
    final uniform = enabled.every(
      (d) =>
          days[d]!.start == days[enabled.first]!.start &&
          days[d]!.end == days[enabled.first]!.end,
    );
    final contiguous =
        enabled.last - enabled.first == enabled.length - 1 &&
        enabled.length > 2;
    final dayPart = contiguous
        ? '${dayNames[enabled.first - 1]}–${dayNames[enabled.last - 1]}'
        : enabled.map((d) => dayNames[d - 1]).join(', ');
    final hours = uniform
        ? '${slotLabel(days[enabled.first]!.start)} – '
              '${slotLabel(days[enabled.first]!.end)}'
        : 'hours vary by day';
    return '$dayPart · $hours · $slotMinutes-min slots';
  }
}

// ---------------- Consultations ----------------

abstract final class ConsultationLogic {
  static const statuses = [
    'scheduled',
    'inProgress',
    'completed',
    'cancelled',
    'noShow',
  ];
  static const modes = ['inPerson', 'telehealth', 'phone'];
  static const modeLabels = {
    'inPerson': 'In person',
    'telehealth': 'Telehealth (external video)',
    'phone': 'Phone',
  };
  static const statusLabels = {
    'scheduled': 'Scheduled',
    'inProgress': 'In progress',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
    'noShow': 'No-show',
  };

  static const _transitions = <String, List<String>>{
    'scheduled': ['inProgress', 'cancelled', 'noShow'],
    'inProgress': ['completed', 'cancelled'],
    'completed': <String>[],
    'cancelled': <String>[],
    'noShow': <String>[],
  };

  static bool canTransition(String from, String to) =>
      (_transitions[from] ?? const []).contains(to);

  static bool isActive(DoctorRecord c) =>
      c['status'] == 'scheduled' || c['status'] == 'inProgress';

  static String? validate({
    required String petName,
    required String mode,
    required String dateIso,
  }) {
    if (petName.trim().isEmpty) return 'Enter the patient name.';
    if (!modes.contains(mode)) return 'Choose how the consultation happens.';
    if (parseIsoDate(dateIso) == null) return 'Choose a consultation date.';
    return null;
  }

  /// Builds a consultation record linked to an appointment/case.
  static DoctorRecord fromAppointment(
    DoctorRecord appt, {
    required String doctorId,
    required String mode,
    bool startNow = false,
    DateTime? now,
  }) {
    final at = (now ?? DateTime.now()).toUtc();
    return {
      'doctorId': doctorId,
      'ownerUid': '${appt['ownerUid'] ?? ''}',
      'appointmentId': '${appt['id'] ?? ''}',
      'petId': appt['petId'],
      'petName': '${appt['petName'] ?? ''}',
      'petSpecies': '${appt['petSpecies'] ?? ''}',
      'reason': '${appt['reason'] ?? ''}',
      'mode': mode,
      'status': startNow ? 'inProgress' : 'scheduled',
      'scheduledDateIso': '${appt['dateIso'] ?? isoDate(at)}',
      'slot': '${appt['slot'] ?? ''}',
      'notes': '',
      'outcome': '',
      'sample': appt['isSample'] == true,
      'createdAtIso': at.toIso8601String(),
      'updatedAtIso': at.toIso8601String(),
      if (startNow) 'startedAtIso': at.toIso8601String(),
    };
  }

  /// Fields for a status change; throws on an illegal transition so the
  /// UI can never silently move a finished consultation.
  static Map<String, dynamic> transitionFields(
    DoctorRecord consult,
    String to, {
    String? outcome,
    String? notes,
    DateTime? now,
  }) {
    final from = '${consult['status'] ?? 'scheduled'}';
    if (!canTransition(from, to)) {
      throw StateError('Consultation cannot move from $from to $to.');
    }
    final at = (now ?? DateTime.now()).toUtc().toIso8601String();
    return {
      'status': to,
      'updatedAtIso': at,
      if (to == 'inProgress') 'startedAtIso': at,
      if (to == 'completed') 'completedAtIso': at,
      if (outcome != null) 'outcome': outcome.trim(),
      if (notes != null) 'notes': notes.trim(),
    };
  }

  static int compare(DoctorRecord a, DoctorRecord b) {
    int rank(DoctorRecord c) => switch (c['status']) {
      'inProgress' => 0,
      'scheduled' => 1,
      _ => 2,
    };
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    final d = '${a['scheduledDateIso']}'.compareTo('${b['scheduledDateIso']}');
    if (d != 0) return d;
    return '${a['slot']}'.compareTo('${b['slot']}');
  }
}

// ---------------- Follow-ups ----------------

abstract final class FollowUpLogic {
  static const statuses = ['pending', 'scheduled', 'completed', 'cancelled'];
  static const statusLabels = {
    'pending': 'To book',
    'scheduled': 'Booked',
    'completed': 'Done',
    'cancelled': 'Cancelled',
  };

  static bool isOpen(DoctorRecord f) =>
      f['status'] == 'pending' || f['status'] == 'scheduled';

  /// 'overdue' | 'today' | 'upcoming' | 'done'
  static String bucket(DoctorRecord f, DateTime today) {
    if (!isOpen(f)) return 'done';
    final due = parseIsoDate(f['dueDateIso']);
    if (due == null) return 'upcoming';
    final t = DateTime(today.year, today.month, today.day);
    if (due.isBefore(t)) return 'overdue';
    if (due.isAtSameMomentAs(t)) return 'today';
    return 'upcoming';
  }

  static String? validate({
    required String petName,
    required String reason,
    required String dueDateIso,
  }) {
    if (petName.trim().isEmpty) return 'Enter the patient name.';
    if (reason.trim().isEmpty) {
      return 'Say what the follow-up is for (e.g. recheck skin).';
    }
    if (parseIsoDate(dueDateIso) == null) return 'Choose a due date.';
    return null;
  }

  static DoctorRecord build({
    required String doctorId,
    required String petName,
    String petSpecies = '',
    String ownerUid = '',
    String appointmentId = '',
    String consultationId = '',
    required String reason,
    required String dueDateIso,
    String notes = '',
    bool sample = false,
    DateTime? now,
  }) {
    final at = (now ?? DateTime.now()).toUtc().toIso8601String();
    return {
      'doctorId': doctorId,
      'ownerUid': ownerUid,
      'appointmentId': appointmentId,
      'consultationId': consultationId,
      'petName': petName.trim(),
      'petSpecies': petSpecies,
      'reason': reason.trim(),
      'dueDateIso': dueDateIso,
      'status': 'pending',
      'notes': notes.trim(),
      'sample': sample,
      'createdAtIso': at,
      'updatedAtIso': at,
    };
  }

  static int compare(DoctorRecord a, DoctorRecord b) {
    final today = DateTime.now();
    int rank(DoctorRecord f) => switch (bucket(f, today)) {
      'overdue' => 0,
      'today' => 1,
      'upcoming' => 2,
      _ => 3,
    };
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    return '${a['dueDateIso']}'.compareTo('${b['dueDateIso']}');
  }
}

// ---------------- Firestore (real mode only) ----------------

class DoctorWorkspaceService {
  DoctorWorkspaceService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static void _refuseSample(DoctorRecord record) {
    if (record['sample'] == true) {
      throw ArgumentError(
        'On-device records must never be written to Firestore.',
      );
    }
  }

  static Stream<List<DoctorRecord>> consultations(String doctorUid) => _db
      .collection('consultations')
      .where('doctorId', isEqualTo: doctorUid)
      .snapshots()
      .map(
        (snap) =>
            snap.docs
                .map((d) => {...d.data(), 'id': d.id})
                .where((c) => c['sample'] != true)
                .toList()
              ..sort(ConsultationLogic.compare),
      );

  static Stream<List<DoctorRecord>> followUps(String doctorUid) => _db
      .collection('followUps')
      .where('doctorId', isEqualTo: doctorUid)
      .snapshots()
      .map(
        (snap) =>
            snap.docs
                .map((d) => {...d.data(), 'id': d.id})
                .where((f) => f['sample'] != true)
                .toList()
              ..sort(FollowUpLogic.compare),
      );

  static Future<String> createConsultation(DoctorRecord record) async {
    _refuseSample(record);
    final ref = _db.collection('consultations').doc();
    await ref.set({...record, 'sample': false});
    return ref.id;
  }

  static Future<void> updateConsultation(
    String id,
    Map<String, dynamic> fields,
  ) => _db.collection('consultations').doc(id).update(fields);

  static Future<String> createFollowUp(DoctorRecord record) async {
    _refuseSample(record);
    final ref = _db.collection('followUps').doc();
    await ref.set({...record, 'sample': false});
    return ref.id;
  }

  static Future<void> updateFollowUp(String id, Map<String, dynamic> fields) =>
      _db.collection('followUps').doc(id).update({
        ...fields,
        'updatedAtIso': DateTime.now().toUtc().toIso8601String(),
      });

  static Future<void> deleteFollowUp(String id) =>
      _db.collection('followUps').doc(id).delete();

  /// Persists availability on the doctor's own user doc and mirrors it
  /// (plus a human summary) to the public directory doc. `verified` is
  /// never touched — verification stays admin-controlled.
  static Future<void> saveAvailability(
    String uid,
    DoctorAvailability availability,
  ) async {
    final map = availability.toMap();
    await _db.collection('users').doc(uid).set({
      'availability': map,
    }, SetOptions(merge: true));
    await _db.collection('doctors').doc(uid).set({
      'availability': map,
      'availabilitySummary': availability.summary,
      'acceptingBookings': availability.acceptingBookings,
    }, SetOptions(merge: true));
  }

  static Future<DoctorAvailability> loadAvailability(String uid) async {
    try {
      final user = await _db.collection('users').doc(uid).get();
      if (user.data()?['availability'] != null) {
        return DoctorAvailability.fromMap(user.data()!['availability']);
      }
      final dir = await _db.collection('doctors').doc(uid).get();
      return DoctorAvailability.fromMap(dir.data()?['availability']);
    } catch (_) {
      return DoctorAvailability.defaults();
    }
  }
}

// ---------------- On-device workspace ----------------

/// On-device consultations/follow-ups (legacy/offline records).
/// Stored in SharedPreferences only; nothing here touches Firestore
/// and nothing is generated or seeded.
class SampleDoctorWorkspace {
  SampleDoctorWorkspace._();

  static const _consultStatusKey = 'doctor_sample_consult_status_v1';
  static const _followUpsKey = 'doctor_sample_followups_v1';

  /// Consultations derived from on-device cases
  /// (confirmed/completed ones), with on-device status overrides.
  static Future<List<DoctorRecord>> consultations(
    List<DoctorRecord> sampleCases,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final overrides = <String, String>{};
    for (final e in prefs.getStringList(_consultStatusKey) ?? const []) {
      final parts = e.split('=');
      if (parts.length == 2) overrides[parts[0]] = parts[1];
    }
    final consults = <DoctorRecord>[];
    for (final c in sampleCases) {
      if (c['status'] != 'confirmed' && c['status'] != 'completed') continue;
      final record = ConsultationLogic.fromAppointment(
        c,
        doctorId: '${c['doctorId']}',
        mode: 'inPerson',
      );
      record['id'] = 'sample-consult-${c['id']}';
      record['sample'] = true;
      final override = overrides[record['id']];
      if (override != null) record['status'] = override;
      consults.add(record);
    }
    consults.sort(ConsultationLogic.compare);
    return consults;
  }

  static Future<void> setConsultationStatus(String id, String status) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = <String, String>{};
    for (final e in prefs.getStringList(_consultStatusKey) ?? const []) {
      final parts = e.split('=');
      if (parts.length == 2) entries[parts[0]] = parts[1];
    }
    entries[id] = status;
    await prefs.setStringList(
      _consultStatusKey,
      entries.entries.map((e) => '${e.key}=${e.value}').toList(),
    );
  }

  /// On-device follow-ups. Starts empty — nothing is generated.
  static Future<List<DoctorRecord>> followUps() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_followUpsKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList()
          ..sort(FollowUpLogic.compare);
      }
    } catch (_) {
      /* corrupt cache -> empty */
    }
    return [];
  }

  static Future<void> _saveFollowUps(List<DoctorRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_followUpsKey, jsonEncode(items));
  }

  static Future<void> addFollowUp(DoctorRecord record) async {
    final items = await followUps();
    record['id'] ??= 'sample-followup-${DateTime.now().microsecondsSinceEpoch}';
    record['sample'] = true;
    items.insert(0, record);
    await _saveFollowUps(items);
  }

  static Future<void> updateFollowUp(
    String id,
    Map<String, dynamic> fields,
  ) async {
    final items = await followUps();
    for (final f in items) {
      if (f['id'] == id) f.addAll(fields);
    }
    await _saveFollowUps(items);
  }

  static Future<void> deleteFollowUp(String id) async {
    final items = await followUps();
    items.removeWhere((f) => f['id'] == id);
    await _saveFollowUps(items);
  }
}
