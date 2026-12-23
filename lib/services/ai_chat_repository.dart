import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pet.dart';
import 'ai_provider.dart';
import 'firebase_auth_service.dart';
import 'notification_service.dart';
import 'report_workflow.dart';

/// One AI-care conversation, optionally scoped to a pet.
class AiConversation {
  final String id;
  final String title;
  final String? petId;
  final String? petName;
  final List<AiMessage> messages;
  final DateTime updatedAt;
  final bool guidedTriage;

  const AiConversation({
    required this.id,
    required this.title,
    this.petId,
    this.petName,
    this.messages = const [],
    required this.updatedAt,
    this.guidedTriage = false,
  });

  AiConversation copyWith({
    String? title,
    List<AiMessage>? messages,
    DateTime? updatedAt,
    bool? guidedTriage,
  }) => AiConversation(
    id: id,
    title: title ?? this.title,
    petId: petId,
    petName: petName,
    messages: messages ?? this.messages,
    updatedAt: updatedAt ?? this.updatedAt,
    guidedTriage: guidedTriage ?? this.guidedTriage,
  );

  Map<String, dynamic> toMap() => {
    'title': title,
    'petId': petId,
    'petName': petName,
    'guidedTriage': guidedTriage,
    // Bounded so a single document stays well under Firestore limits.
    'messages': messages
        .skip(messages.length > 100 ? messages.length - 100 : 0)
        .map((m) => m.toMap())
        .toList(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory AiConversation.fromMap(String id, Map<String, dynamic> map) {
    final raw = map['messages'];
    return AiConversation(
      id: id,
      title: map['title']?.toString() ?? 'AI care chat',
      petId: map['petId']?.toString(),
      petName: map['petName']?.toString(),
      guidedTriage: map['guidedTriage'] as bool? ?? false,
      messages: raw is List
          ? raw
                .whereType<Map>()
                .map((m) => AiMessage.fromMap(Map<String, dynamic>.from(m)))
                .toList()
          : const [],
      updatedAt:
          parsePetDate(map['updatedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Persists AI conversations to Firestore `users/{uid}/aiConversations`
/// when signed in, with a local SharedPreferences fallback (signed out,
/// offline, or Firestore unavailable) so history is never silently lost.
/// Local copies are keyed per uid (or 'guest') to avoid account leakage.
class AiChatRepository {
  AiChatRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  static const _localPrefix = 'vetaware_ai_conversations_';

  String get _uid => FirebaseAuthService.currentUser?.uid ?? 'guest';
  bool get _signedIn => FirebaseAuthService.currentUser != null;

  FirebaseFirestore? get _firestore {
    if (_firestoreOverride != null) return _firestoreOverride;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null; // e.g. widget tests without Firebase
    }
  }

  CollectionReference<Map<String, dynamic>>? get _collection {
    final uid = FirebaseAuthService.currentUser?.uid;
    final firestore = _firestore;
    if (uid == null || firestore == null) return null;
    return firestore.collection('users').doc(uid).collection('aiConversations');
  }

  Future<List<AiConversation>> loadAll() async {
    final collection = _collection;
    if (collection != null) {
      try {
        final snapshot = await collection
            .orderBy('updatedAt', descending: true)
            .limit(50)
            .get();
        final remote = snapshot.docs
            .map((d) => AiConversation.fromMap(d.id, d.data()))
            .toList();
        await _saveLocal(remote); // keep the offline fallback fresh
        return remote;
      } catch (_) {
        // Fall through to the local copy; UI labels the source honestly
        // via [lastLoadWasLocal].
        lastLoadWasLocal = true;
      }
    } else {
      lastLoadWasLocal = true;
    }
    return _loadLocal();
  }

  /// True when the most recent [loadAll] served the local fallback.
  bool lastLoadWasLocal = false;

  Future<void> save(AiConversation conversation) async {
    final all = await _loadLocal();
    final index = all.indexWhere((c) => c.id == conversation.id);
    if (index >= 0) {
      all[index] = conversation;
    } else {
      all.insert(0, conversation);
    }
    all.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _saveLocal(all.take(50).toList());

    final collection = _collection;
    if (collection != null) {
      // Best-effort cloud sync; the local copy above is already durable.
      try {
        await collection.doc(conversation.id).set(conversation.toMap());
      } catch (_) {}
    }
  }

  Future<void> delete(String id) async {
    final all = await _loadLocal()
      ..removeWhere((c) => c.id == id);
    await _saveLocal(all);
    final collection = _collection;
    if (collection != null) {
      try {
        await collection.doc(id).delete();
      } catch (_) {}
    }
  }

  // ------------------------------------------------ report workflow
  // Draft → Sent → Viewed → Accepted → In Review → Completed → Closed
  // (see report_workflow.dart for transitions and who may perform them).

  ({String uid, FirebaseFirestore firestore}) _requireSignedIn() {
    final uid = FirebaseAuthService.currentUser?.uid;
    final firestore = _firestore;
    if (uid == null || firestore == null) {
      throw StateError(
        'Sign in to share a report — sharing needs your account so the '
        'doctor can see who sent it.',
      );
    }
    return (uid: uid, firestore: firestore);
  }

  Map<String, dynamic> _statusEvent(ReportStatus status, String uid) =>
      ReportStatusEvent(
        status: status,
        at: DateTime.now().toUtc(),
        byUid: uid,
      ).toMap();

  /// Saves a report as a Draft (owner-only, not yet shared).
  Future<String> saveDraftReport({
    required String title,
    required String reportText,
    required String pdfBase64,
    String? petName,
  }) async {
    final (:uid, :firestore) = _requireSignedIn();
    final doc = firestore.collection('sharedReports').doc();
    await doc.set({
      'ownerUid': uid,
      'ownerName': FirebaseAuthService.displayName,
      'doctorUid': null,
      'doctorName': null,
      'petName': petName,
      'title': title,
      'reportText': reportText,
      'pdfBase64': pdfBase64,
      'consentGiven': false,
      'status': ReportStatus.draft.name,
      'statusHistory': [_statusEvent(ReportStatus.draft, uid)],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Shares a generated report with a doctor, only ever called after the
  /// user gives explicit consent in the UI. Creates the report directly
  /// in Sent status (or sends an existing draft when [draftId] is given).
  /// Stored in `sharedReports`, addressed by doctor uid when known, else
  /// by doctor name for the clinic to claim. Returns the document id.
  Future<String> shareReport({
    required String title,
    required String reportText,
    required String pdfBase64,
    String? petName,
    String? doctorUid,
    String? doctorName,
    String? draftId,
  }) async {
    final (:uid, :firestore) = _requireSignedIn();
    final doc = draftId != null
        ? firestore.collection('sharedReports').doc(draftId)
        : firestore.collection('sharedReports').doc();
    final data = <String, dynamic>{
      'ownerUid': uid,
      'ownerName': FirebaseAuthService.displayName,
      'doctorUid': doctorUid,
      'doctorName': doctorName,
      'petName': petName,
      'title': title,
      'reportText': reportText,
      'pdfBase64': pdfBase64,
      'consentGiven': true,
      'status': ReportStatus.sent.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (draftId != null) {
      data['statusHistory'] = FieldValue.arrayUnion([
        _statusEvent(ReportStatus.sent, uid),
      ]);
      await doc.update(data);
    } else {
      data['statusHistory'] = [_statusEvent(ReportStatus.sent, uid)];
      data['createdAt'] = FieldValue.serverTimestamp();
      await doc.set(data);
    }
    // Notification triggers: doctor's center + my own confirmation.
    if (doctorUid != null && doctorUid.isNotEmpty) {
      await NotificationService.instance.notifyUser(
        recipientUid: doctorUid,
        kind: NotificationKind.reportShared,
        title: 'New care report shared with you',
        body:
            '${FirebaseAuthService.displayName} shared "$title"'
            '${petName != null ? ' about $petName' : ''}. Status: Sent.',
        dedupeKey: 'report_${doc.id}_sent',
      );
    }
    await NotificationService.instance.notify(
      kind: NotificationKind.reportShared,
      title: 'Report sent',
      body:
          '"$title" is now Sent'
          '${doctorName != null ? ' to $doctorName' : ''}.',
      dedupeKey: 'report_${doc.id}_sent_mine',
    );
    return doc.id;
  }

  /// Reports I own or that were shared with me as doctor, newest first.
  Stream<List<SharedReport>> watchSharedReports() {
    final (:uid, :firestore) = _requireSignedIn();
    final collection = firestore.collection('sharedReports');
    // Two queries merged client-side (Firestore has no OR across fields
    // without composite setup); dedupe by document id.
    late StreamController<List<SharedReport>> controller;
    final byId = <String, SharedReport>{};
    final subscriptions = <StreamSubscription<dynamic>>[];
    void emit() {
      final list = byId.values.toList()
        ..sort(
          (a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(0)).compareTo(
            a.updatedAt ?? a.createdAt ?? DateTime(0),
          ),
        );
      if (!controller.isClosed) controller.add(list);
    }

    controller = StreamController<List<SharedReport>>(
      onListen: () {
        for (final field in ['ownerUid', 'doctorUid']) {
          subscriptions.add(
            collection.where(field, isEqualTo: uid).snapshots().listen((
              snapshot,
            ) {
              for (final doc in snapshot.docs) {
                byId[doc.id] = SharedReport.fromMap(doc.id, doc.data());
              }
              emit();
            }, onError: controller.addError),
          );
        }
      },
      onCancel: () async {
        for (final sub in subscriptions) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }

  /// Advances a report's workflow status, enforcing the transition map
  /// and role rules (doctor actions vs owner actions), appending to
  /// statusHistory and notifying the other party.
  Future<void> updateReportStatus(
    SharedReport report,
    ReportStatus target,
  ) async {
    final (:uid, :firestore) = _requireSignedIn();
    if (!report.status.canTransitionTo(target)) {
      throw StateError(
        'A report cannot go from ${report.status.label} '
        'to ${target.label}.',
      );
    }
    if (!report.actionsFor(uid).contains(target)) {
      throw StateError(
        target.isDoctorAction
            ? 'Only the doctor this report was shared with can mark it '
                  '${target.label}.'
            : 'Only the report owner can do that.',
      );
    }
    await firestore.collection('sharedReports').doc(report.id).update({
      'status': target.name,
      'statusHistory': FieldValue.arrayUnion([_statusEvent(target, uid)]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final otherUid = report.isOwner(uid) ? report.doctorUid : report.ownerUid;
    if (otherUid != null && otherUid.isNotEmpty) {
      await NotificationService.instance.notifyUser(
        recipientUid: otherUid,
        kind: NotificationKind.reportStatus,
        title: 'Report ${target.label}',
        body: '"${report.title}" is now ${target.label}.',
        dedupeKey: 'report_${report.id}_${target.name}',
      );
    }
    await NotificationService.instance.notify(
      kind: NotificationKind.reportStatus,
      title: 'Report ${target.label}',
      body: '"${report.title}" is now ${target.label}.',
      dedupeKey: 'report_${report.id}_${target.name}_mine',
    );
  }

  bool get isSignedIn => _signedIn;

  Future<List<AiConversation>> _loadLocal() async {
    try {
      final prefs = SharedPreferencesAsync();
      final raw = await prefs.getString('$_localPrefix$_uid');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final result =
          decoded
              .whereType<Map>()
              .map(
                (m) => AiConversation.fromMap(
                  m['id']?.toString() ?? '',
                  Map<String, dynamic>.from(m),
                ),
              )
              .where((c) => c.id.isNotEmpty)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return result;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocal(List<AiConversation> conversations) async {
    try {
      final prefs = SharedPreferencesAsync();
      await prefs.setString(
        '$_localPrefix$_uid',
        jsonEncode([
          for (final c in conversations) {'id': c.id, ...c.toMap()},
        ]),
      );
    } catch (_) {}
  }
}
