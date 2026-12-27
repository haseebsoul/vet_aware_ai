import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_auth_service.dart';

/// Slice 5 (SRS features) persistence + pure logic.
///
/// Every record is a JSON-safe map: {id, kind, ownerUid, createdAtIso,
/// updatedAtIso, synced, ...fields}. Records are always saved on-device
/// first (offline cache), then mirrored to Firestore when signed in.
/// Sample/demo records (`sample: true`, created in the doctor SAMPLE or
/// on-device mode) are the exception: they stay on this device only, are
/// never mirrored to Firestore, and are filtered out of the real
/// doctor view by [Slice5Store.visibleOfKind].
///  - private kinds -> users/{uid}/slice5Records/{id}
///  - lostFound     -> lostFoundPosts/{id}        (public board)
///  - familyShare   -> petShares/{inviteCode}     (redeemable by code)
///  - review        -> appointmentReviews/{id}    (readable when signed in)
/// `synced` is only true after the Firestore write succeeds, so the UI
/// never claims cloud storage it does not have.
typedef Slice5Record = Map<String, dynamic>;

abstract final class Slice5Kind {
  static const medication = 'medication';
  static const familyShare = 'familyShare';
  static const redeemedShare = 'redeemedShare';
  static const emergencyProfile = 'emergencyProfile';
  static const lostFound = 'lostFound';
  static const soapNote = 'soapNote';
  static const prescription = 'prescription';
  static const labRequest = 'labRequest';
  static const credential = 'credential';
  static const roleItem = 'roleItem';
  static const review = 'review';
}

class Slice5Store {
  Slice5Store._();
  static final ValueNotifier<int> version = ValueNotifier<int>(0);
  static final List<Slice5Record> records = [];
  static bool _loaded = false;
  static DateTime? lastSyncAt;
  static const _key = 'slice5_records_v1';
  static const _syncKey = 'slice5_last_sync_iso';

  static String? get _uid => FirebaseAuthService.uid;

  static List<Slice5Record> ofKind(String kind) =>
      records.where((r) => r['kind'] == kind).toList()..sort(
        (a, b) => '${b['updatedAtIso']}'.compareTo('${a['updatedAtIso']}'),
      );

  static bool isSample(Slice5Record r) => r['sample'] == true;

  /// Records of [kind] visible in the current doctor mode.
  ///
  /// Real mode (`sampleMode: false`): only the signed-in doctor's own
  /// non-sample records — sample/demo records and records cached by a
  /// different account on this device never leak into the real view.
  /// On-device mode: only on-device records, so real patient
  /// records are never mixed into that view.
  static List<Slice5Record> visibleOfKind(
    String kind, {
    required bool sampleMode,
  }) {
    final uid = _uid;
    return ofKind(kind).where((r) {
      if (sampleMode) return isSample(r);
      return !isSample(r) && uid != null && r['ownerUid'] == uid;
    }).toList();
  }

  static Future<void> ensureLoaded({bool refreshRemote = false}) async {
    if (!_loaded) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_key);
        if (raw != null) {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            records
              ..clear()
              ..addAll(
                decoded.whereType<Map>().map(
                  (m) => Map<String, dynamic>.from(m),
                ),
              );
          }
        }
        lastSyncAt = DateTime.tryParse(prefs.getString(_syncKey) ?? '');
      } catch (_) {
        /* in-memory fallback */
      }
      _loaded = true;
      version.value++;
    }
    if (refreshRemote) await _pullRemote();
  }

  static Future<void> _persistLocal() async {
    version.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(records));
      if (lastSyncAt != null) {
        await prefs.setString(_syncKey, lastSyncAt!.toIso8601String());
      }
    } catch (_) {}
  }

  static DocumentReference<Map<String, dynamic>>? _remoteRef(Slice5Record r) {
    // On-device records never leave the device.
    if (isSample(r)) return null;
    final uid = _uid;
    if (uid == null) return null;
    final db = FirebaseFirestore.instance;
    return switch (r['kind']) {
      Slice5Kind.lostFound => db.collection('lostFoundPosts').doc('${r['id']}'),
      Slice5Kind.familyShare => db.collection('petShares').doc('${r['code']}'),
      Slice5Kind.review =>
        db.collection('appointmentReviews').doc('${r['id']}'),
      _ =>
        db
            .collection('users')
            .doc(uid)
            .collection('slice5Records')
            .doc('${r['id']}'),
    };
  }

  /// Saves locally, then mirrors to Firestore when signed in.
  /// Returns true when the cloud copy was written.
  static Future<bool> save(Slice5Record record) async {
    await ensureLoaded();
    final now = DateTime.now().toUtc().toIso8601String();
    record['id'] ??= newId('${record['kind']}');
    // Sample records get a sentinel owner so they can never be
    // mistaken for the signed-in account's real records.
    record['ownerUid'] = isSample(record)
        ? 'sample-demo'
        : (_uid ?? record['ownerUid'] ?? 'local');
    record['createdAtIso'] ??= now;
    record['updatedAtIso'] = now;
    final i = records.indexWhere((r) => r['id'] == record['id']);
    if (i >= 0) {
      records[i] = record;
    } else {
      records.insert(0, record);
    }
    await _persistLocal();
    final ref = _remoteRef(record);
    if (ref == null) {
      record['synced'] = false;
      await _persistLocal();
      return false;
    }
    try {
      await ref.set({...record, 'synced': true});
      record['synced'] = true;
      lastSyncAt = DateTime.now();
      await _persistLocal();
      return true;
    } catch (_) {
      record['synced'] = false;
      await _persistLocal();
      return false;
    }
  }

  static Future<void> delete(Slice5Record record) async {
    await ensureLoaded();
    records.removeWhere((r) => r['id'] == record['id']);
    await _persistLocal();
    try {
      await _remoteRef(record)?.delete();
    } catch (_) {
      /* local delete stands; cloud copy may remain */
    }
  }

  static Future<void> _pullRemote() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final db = FirebaseFirestore.instance;
      final snaps = await Future.wait([
        db.collection('users').doc(uid).collection('slice5Records').get(),
        db.collection('lostFoundPosts').limit(100).get(),
        db.collection('appointmentReviews').limit(100).get(),
      ]);
      var changed = false;
      for (final snap in snaps) {
        for (final doc in snap.docs) {
          // Legacy sample records that synced before the sample guard
          // existed are not imported back into the local cache.
          if (doc.data()['sample'] == true) continue;
          final remote = {...doc.data(), 'id': doc.data()['id'] ?? doc.id};
          final i = records.indexWhere((r) => r['id'] == remote['id']);
          if (i < 0) {
            records.add(remote);
            changed = true;
          } else if ('${remote['updatedAtIso']}'.compareTo(
                '${records[i]['updatedAtIso']}',
              ) >
              0) {
            records[i] = remote;
            changed = true;
          }
        }
      }
      lastSyncAt = DateTime.now();
      if (changed) await _persistLocal();
      version.value++;
    } catch (_) {
      /* offline: local cache is the source of truth */
    }
  }

  /// Redeem lookup: local first, then the public petShares collection.
  static Future<Slice5Record?> findShareByCode(String code) async {
    await ensureLoaded();
    final normalized = InviteCode.normalize(code);
    for (final r in ofKind(Slice5Kind.familyShare)) {
      if (r['code'] == normalized) return r;
    }
    if (_uid == null) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('petShares')
          .doc(normalized)
          .get();
      return doc.exists ? doc.data() : null;
    } catch (_) {
      return null;
    }
  }

  /// Records waiting to sync. On-device records are excluded: they
  /// are on-device only by design and will never sync.
  static int get unsyncedCount =>
      records.where((r) => r['synced'] != true && !isSample(r)).length;

  /// Best-effort Firestore offline persistence (web needs an explicit
  /// opt-in; mobile/desktop persist by default). Returns a human note.
  static Future<String> enableOfflineCache() async {
    try {
      if (kIsWeb) {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
        );
      }
      return 'Firestore offline persistence is on: signed-in data is '
          'cached on this device and syncs when you reconnect. '
          'Slice 5 records also keep an on-device copy '
          '(${records.length} cached, $unsyncedCount waiting to sync).';
    } catch (_) {
      return 'On-device cache is active (${records.length} records, '
          '$unsyncedCount waiting to sync). Firestore web persistence '
          'could not be enabled in this browser session (another tab '
          'may hold it), so cloud data needs a connection here.';
    }
  }

  static String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-'
      '${Random().nextInt(99999)}';

  /// Test hook.
  static void resetForTest() {
    records.clear();
    _loaded = false;
    lastSyncAt = null;
  }
}

// ---------------- Pure logic (unit-tested) ----------------

abstract final class InviteCode {
  // Unambiguous alphabet: no 0/O, 1/I/L.
  static const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static String generate(Random random, {int length = 6}) => List.generate(
    length,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
  static String normalize(String input) =>
      input.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  static bool isValid(String input) {
    final c = normalize(input);
    return c.length == 6 && c.split('').every(alphabet.contains);
  }

  static bool isExpired(Slice5Record share, DateTime now) {
    final exp = DateTime.tryParse('${share['expiresAtIso'] ?? ''}');
    return exp == null || now.isAfter(exp);
  }
}

abstract final class MedicationLogic {
  static const slotLabels = ['Morning', 'Midday', 'Evening', 'Night'];

  /// takenLog entries are 'yyyy-MM-dd#slotIndex'.
  static String logKey(DateTime day, int slot) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}#$slot';

  static bool isTaken(Slice5Record med, DateTime day, int slot) =>
      (med['takenLog'] as List? ?? const []).contains(logKey(day, slot));

  /// Toggles a dose; stock moves with it (never below zero).
  static void toggleDose(Slice5Record med, DateTime day, int slot) {
    final log = List<String>.from(
      (med['takenLog'] as List? ?? const []).map((e) => '$e'),
    );
    final key = logKey(day, slot);
    var stock = (med['stock'] as num?)?.toInt() ?? 0;
    if (log.contains(key)) {
      log.remove(key);
      stock++;
    } else {
      log.add(key);
      if (stock > 0) stock--;
    }
    med['takenLog'] = log;
    med['stock'] = stock;
  }

  /// Adherence over the last [days] days including today (0..1), or
  /// null when the course has not started / has no schedule.
  static double? adherence(Slice5Record med, DateTime now, {int days = 7}) {
    final perDay = (med['dosesPerDay'] as num?)?.toInt() ?? 0;
    if (perDay <= 0) return null;
    final start = DateTime.tryParse('${med['startIso'] ?? ''}');
    var expected = 0;
    var taken = 0;
    for (var d = 0; d < days; d++) {
      final day = DateTime(now.year, now.month, now.day - d);
      if (start != null &&
          day.isBefore(DateTime(start.year, start.month, start.day))) {
        continue;
      }
      expected += perDay;
      for (var s = 0; s < perDay; s++) {
        if (isTaken(med, day, s)) taken++;
      }
    }
    return expected == 0 ? null : taken / expected;
  }

  static bool isLowStock(Slice5Record med) {
    final stock = (med['stock'] as num?)?.toInt() ?? 0;
    final perDay = (med['dosesPerDay'] as num?)?.toInt() ?? 1;
    return stock <= perDay * 3; // ~3 days left
  }

  static String? validate({
    required String petName,
    required String medicine,
    required String dose,
    required int dosesPerDay,
  }) {
    if (petName.trim().isEmpty) return 'Choose or enter the pet.';
    if (medicine.trim().isEmpty) return 'Enter the medicine name.';
    if (dose.trim().isEmpty) {
      return 'Enter the dose exactly as your vet prescribed it.';
    }
    if (dosesPerDay < 1 || dosesPerDay > 4) {
      return 'Doses per day must be between 1 and 4.';
    }
    return null;
  }
}

abstract final class EmergencyPayload {
  /// Plain-text payload: readable by any QR scanner, no app needed.
  static String build(Slice5Record p) {
    final lines = <String>[
      'VETAWARE EMERGENCY PET PROFILE',
      'Pet: ${p['petName']} (${p['species']}'
          '${'${p['breed']}'.isEmpty ? '' : ', ${p['breed']}'}'
          '${p['age'] == null ? '' : ', ${p['age']} yrs'})',
      if ('${p['conditions'] ?? ''}'.trim().isNotEmpty)
        'Conditions/allergies: ${p['conditions']}',
      if ('${p['medications'] ?? ''}'.trim().isNotEmpty)
        'Medications: ${p['medications']}',
      if ('${p['vaccination'] ?? ''}'.trim().isNotEmpty)
        'Vaccination: ${p['vaccination']}',
      'Owner: ${p['ownerName']}',
      if (p['includePhone'] == true && '${p['phone'] ?? ''}'.isNotEmpty)
        'Owner phone: ${p['phone']}',
      if ('${p['vetName'] ?? ''}'.trim().isNotEmpty)
        'Vet: ${p['vetName']}'
            '${'${p['vetPhone'] ?? ''}'.isEmpty ? '' : ' ${p['vetPhone']}'}',
      'If found, please contact the owner or nearest vet clinic.',
    ];
    return lines.join('\n');
  }

  static String? validate(Slice5Record p) {
    if ('${p['petName'] ?? ''}'.trim().isEmpty) return 'Enter the pet name.';
    if ('${p['ownerName'] ?? ''}'.trim().isEmpty) {
      return 'Enter the owner name shown on the tag.';
    }
    if (p['includePhone'] == true &&
        '${p['phone'] ?? ''}'.replaceAll(RegExp(r'\D'), '').length < 7) {
      return 'Enter a valid phone number, or turn off phone sharing.';
    }
    return null;
  }
}

abstract final class LostFoundLogic {
  static List<Slice5Record> filter(
    List<Slice5Record> posts, {
    String type = 'all',
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return posts.where((p) {
      if (type != 'all' && p['postType'] != type) return false;
      if (q.isEmpty) return true;
      return '${p['petName']} ${p['species']} ${p['area']} ${p['description']}'
          .toLowerCase()
          .contains(q);
    }).toList();
  }

  static String? validate(Slice5Record p) {
    if ('${p['petName'] ?? ''}'.trim().isEmpty) return 'Enter the pet name.';
    if ('${p['area'] ?? ''}'.trim().isEmpty) {
      return 'Enter the area where the pet was lost/found.';
    }
    if ('${p['contact'] ?? ''}'.trim().isEmpty) {
      return 'Enter a contact (phone or email) for sightings.';
    }
    return null;
  }
}

abstract final class ClinicalLogic {
  static bool soapComplete(Slice5Record n) => [
    'subjective',
    'objective',
    'assessment',
    'plan',
  ].every((k) => '${n[k] ?? ''}'.trim().isNotEmpty);

  static String? validatePrescriptionItem(Map<String, dynamic> item) {
    if ('${item['drug'] ?? ''}'.trim().isEmpty) return 'Enter the medicine.';
    if ('${item['dose'] ?? ''}'.trim().isEmpty) return 'Enter the dose.';
    if ('${item['frequency'] ?? ''}'.trim().isEmpty) {
      return 'Enter how often it is given.';
    }
    final days = (item['days'] as num?)?.toInt() ?? 0;
    if (days < 1 || days > 365) return 'Duration must be 1-365 days.';
    return null;
  }

  static String prescriptionText(Slice5Record rx) {
    final items = (rx['items'] as List? ?? const []).whereType<Map>().map(
      (m) => Map<String, dynamic>.from(m),
    );
    final buf = StringBuffer()
      ..writeln('VetAware digital prescription')
      ..writeln('Patient: ${rx['patientName']} (${rx['species'] ?? ''})')
      ..writeln('Doctor: ${rx['doctorName'] ?? ''}')
      ..writeln('Date: ${'${rx['createdAtIso'] ?? ''}'.split('T').first}');
    for (final i in items) {
      buf.writeln(
        '- ${i['drug']} ${i['dose']}, ${i['frequency']}, ${i['days']} days'
        '${'${i['instructions'] ?? ''}'.isEmpty ? '' : ' (${i['instructions']})'}',
      );
    }
    if ('${rx['notes'] ?? ''}'.trim().isNotEmpty) {
      buf.writeln('Notes: ${rx['notes']}');
    }
    buf.writeln('Give only as directed by the prescribing veterinarian.');
    return buf.toString();
  }

  static const labStatuses = [
    'requested',
    'sampleCollected',
    'resultReady',
    'reviewed',
  ];
  static String nextLabStatus(String current) {
    final i = labStatuses.indexOf(current);
    return i < 0 || i == labStatuses.length - 1 ? current : labStatuses[i + 1];
  }
}

abstract final class ReviewLogic {
  static String? validate({required int stars, required String comment}) {
    if (stars < 1 || stars > 5) return 'Choose a star rating (1-5).';
    if (comment.trim().length > 1000) return 'Review is too long.';
    return null;
  }

  static double? average(List<Slice5Record> reviews) {
    if (reviews.isEmpty) return null;
    final sum = reviews.fold<num>(
      0,
      (a, r) => a + ((r['stars'] as num?)?.toDouble() ?? 0),
    );
    return sum / reviews.length;
  }
}

abstract final class RoleLogic {
  static const roles = ['clinic', 'shelter', 'vendor'];
  static const categories = {
    'clinic': ['Appointment', 'Staff', 'Service'],
    'shelter': ['Animal', 'Adoption', 'Foster'],
    'vendor': ['Product', 'Order', 'Delivery'],
  };
  static const statuses = {
    'clinic': ['scheduled', 'inProgress', 'done', 'cancelled'],
    'shelter': ['available', 'reserved', 'adopted', 'fostered'],
    'vendor': ['listed', 'ordered', 'shipped', 'delivered'],
  };
  static String nextStatus(String role, String current) {
    final list = statuses[role] ?? const ['open', 'done'];
    final i = list.indexOf(current);
    return i < 0 || i == list.length - 1 ? list.first : list[i + 1];
  }

  static Map<String, int> stats(List<Slice5Record> items) {
    final out = <String, int>{'total': items.length};
    for (final i in items) {
      out['${i['status']}'] = (out['${i['status']}'] ?? 0) + 1;
      out['cat:${i['category']}'] = (out['cat:${i['category']}'] ?? 0) + 1;
    }
    return out;
  }
}

abstract final class VoiceNoteLogic {
  static const maxSeconds = 60;
  static const maxBase64Length = 700000; // Firestore doc safety cap
  static String? validate({
    required int durationMs,
    required int base64Length,
  }) {
    if (durationMs < 500) return 'That voice note is too short.';
    if (durationMs > maxSeconds * 1000) {
      return 'Voice notes are limited to $maxSeconds seconds.';
    }
    if (base64Length > maxBase64Length) {
      return 'That voice note is too large to send. Record a shorter one.';
    }
    return null;
  }

  static String durationLabel(int ms) {
    final s = (ms / 1000).round();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}
