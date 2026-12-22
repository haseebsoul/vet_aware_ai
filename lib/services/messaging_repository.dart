import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pet.dart';
import 'firebase_auth_service.dart';
import 'notification_service.dart';

/// Firestore 1-1 messaging.
///
/// Schema:
///   conversations/{conversationId}
///     participants: [uidA, uidB]            (sorted; id = uidA_uidB)
///     participantNames: {uid: displayName}
///     lastMessage, lastMessageAt, lastSenderId
///     unreadCounts: {uid: int}
///     typing: {uid: bool}
///     mutedBy: [uid]
///     messages/{messageId}
///       senderId, text, imageBase64?, createdAt, readBy: [uid]
///
/// Access is enforced by firestore.rules (participants only).
class ChatConversation {
  final String id;
  final List<String> participants;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final Map<String, int> unreadCounts;
  final Map<String, bool> typing;
  final List<String> mutedBy;

  const ChatConversation({
    required this.id,
    required this.participants,
    this.participantNames = const {},
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastSenderId,
    this.unreadCounts = const {},
    this.typing = const {},
    this.mutedBy = const [],
  });

  String otherUid(String myUid) =>
      participants.firstWhere((p) => p != myUid, orElse: () => '');
  String otherName(String myUid) =>
      participantNames[otherUid(myUid)] ?? 'VetAware user';
  int unreadFor(String myUid) => unreadCounts[myUid] ?? 0;
  bool isMutedFor(String myUid) => mutedBy.contains(myUid);
  bool otherIsTyping(String myUid) => typing[otherUid(myUid)] ?? false;

  factory ChatConversation.fromMap(String id, Map<String, dynamic> map) {
    Map<String, T> typedMap<T>(Object? raw) => raw is Map
        ? raw.map((k, v) => MapEntry(k.toString(), v as T))
        : <String, T>{};
    return ChatConversation(
      id: id,
      participants: (map['participants'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      participantNames: typedMap<String>(
        (map['participantNames'] as Map?)?.map(
          (k, v) => MapEntry(k, v.toString()),
        ),
      ),
      lastMessage: map['lastMessage']?.toString() ?? '',
      lastMessageAt: parsePetDate(map['lastMessageAt']),
      lastSenderId: map['lastSenderId']?.toString(),
      unreadCounts: (map['unreadCounts'] as Map? ?? const {}).map(
        (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
      ),
      typing: (map['typing'] as Map? ?? const {}).map(
        (k, v) => MapEntry(k.toString(), v as bool? ?? false),
      ),
      mutedBy: (map['mutedBy'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final String? imageBase64;
  final String? audioBase64;
  final int? audioDurationMs;
  final DateTime? createdAt;
  final List<String> readBy;

  const ChatMessage({
    required this.id,
    required this.senderId,
    this.text = '',
    this.imageBase64,
    this.audioBase64,
    this.audioDurationMs,
    this.createdAt,
    this.readBy = const [],
  });

  bool readByOther(String myUid) => readBy.any((uid) => uid != myUid);

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessage(
        id: id,
        senderId: map['senderId']?.toString() ?? '',
        text: map['text']?.toString() ?? '',
        imageBase64: map['imageBase64']?.toString(),
        audioBase64: map['audioBase64']?.toString(),
        audioDurationMs: (map['audioDurationMs'] as num?)?.toInt(),
        createdAt: parsePetDate(map['createdAt']),
        readBy: (map['readBy'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class MessagingException implements Exception {
  final String message;
  const MessagingException(this.message);
  @override
  String toString() => message;
}

class MessagingRepository {
  MessagingRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  static const _mutePrefix = 'vetaware_muted_chats_';

  String get myUid {
    final uid = FirebaseAuthService.currentUser?.uid;
    if (uid == null) {
      throw const MessagingException(
        'Sign in to use messages — chats are tied to your account.',
      );
    }
    return uid;
  }

  bool get isSignedIn => FirebaseAuthService.currentUser != null;

  FirebaseFirestore get _firestore {
    if (_firestoreOverride != null) return _firestoreOverride;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      throw const MessagingException('Messaging is unavailable right now.');
    }
  }

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _firestore.collection('conversations');

  /// Deterministic id so both participants land in the same conversation.
  static String conversationIdFor(String uidA, String uidB) {
    final sorted = [uidA, uidB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Stream<List<ChatConversation>> watchConversations() {
    final uid = myUid;
    return _conversations
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final list =
              snapshot.docs
                  .map((d) => ChatConversation.fromMap(d.id, d.data()))
                  .toList()
                ..sort(
                  (a, b) => (b.lastMessageAt ?? DateTime(0)).compareTo(
                    a.lastMessageAt ?? DateTime(0),
                  ),
                );
          return list;
        })
        .handleError((Object e) => throw MessagingException(_friendly(e)));
  }

  Stream<ChatConversation?> watchConversation(String conversationId) {
    return _conversations
        .doc(conversationId)
        .snapshots()
        .map(
          (doc) => doc.exists && doc.data() != null
              ? ChatConversation.fromMap(doc.id, doc.data()!)
              : null,
        )
        .handleError((Object e) => throw MessagingException(_friendly(e)));
  }

  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _conversations
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt')
        .limitToLast(200)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList(),
        )
        .handleError((Object e) => throw MessagingException(_friendly(e)));
  }

  /// Creates (or returns) the 1-1 conversation with [otherUid].
  Future<String> ensureConversation({
    required String otherUid,
    required String otherName,
  }) async {
    final uid = myUid;
    if (otherUid.trim().isEmpty || otherUid == uid) {
      throw const MessagingException(
        'Enter the other person\'s VetAware user ID (not your own).',
      );
    }
    final id = conversationIdFor(uid, otherUid.trim());
    final doc = _conversations.doc(id);
    try {
      // Participant-only read rules deny GET on a not-yet-created
      // conversation (403, not "not found"), so permission-denied here
      // means "absent" — proceed to create; the create rules still
      // require us to be one of the two participants.
      bool exists;
      try {
        exists = (await doc.get()).exists;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
        exists = false;
      }
      if (!exists) {
        try {
          await doc.set({
            'participants': [uid, otherUid.trim()]..sort(),
            'participantNames': {
              uid: FirebaseAuthService.displayName,
              otherUid.trim(): otherName.trim().isEmpty
                  ? 'VetAware user'
                  : otherName.trim(),
            },
            'lastMessage': '',
            'lastMessageAt': FieldValue.serverTimestamp(),
            'lastSenderId': null,
            'unreadCounts': {uid: 0, otherUid.trim(): 0},
            'typing': {uid: false, otherUid.trim(): false},
            'mutedBy': <String>[],
            'createdAt': FieldValue.serverTimestamp(),
          });
        } on FirebaseException catch (e) {
          // Lost a create race with the other participant: the doc now
          // exists and we can read it as a participant — that is success.
          if (e.code != 'permission-denied' || !(await doc.get()).exists) {
            rethrow;
          }
        }
      }
      return id;
    } catch (e) {
      throw MessagingException(_friendly(e));
    }
  }

  Future<void> sendMessage({
    required String conversationId,
    required String otherUid,
    String text = '',
    String? imageBase64,
    String? audioBase64,
    int? audioDurationMs,
  }) async {
    final uid = myUid;
    final trimmed = text.trim();
    if (trimmed.isEmpty &&
        (imageBase64 == null || imageBase64.isEmpty) &&
        (audioBase64 == null || audioBase64.isEmpty)) {
      return;
    }
    if (imageBase64 != null && imageBase64.length > 700000) {
      throw const MessagingException(
        'That image is too large to send. Try a smaller photo.',
      );
    }
    if (audioBase64 != null && audioBase64.length > 700000) {
      throw const MessagingException(
        'That voice note is too large to send. Record a shorter one.',
      );
    }
    final conversation = _conversations.doc(conversationId);
    try {
      final batch = _firestore.batch();
      final messageDoc = conversation.collection('messages').doc();
      batch.set(messageDoc, {
        'senderId': uid,
        'text': trimmed,
        'imageBase64': imageBase64,
        'audioBase64': audioBase64,
        'audioDurationMs': audioDurationMs,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [uid],
      });
      batch.update(conversation, {
        'lastMessage': trimmed.isNotEmpty
            ? trimmed
            : (audioBase64 != null ? 'Voice note' : 'Photo'),
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderId': uid,
        'unreadCounts.$otherUid': FieldValue.increment(1),
        'typing.$uid': false,
      });
      await batch.commit();
      // Notification trigger for the recipient, deduped by message ID;
      // their device applies per-chat mute + quiet hours on surfacing.
      await NotificationService.instance.notifyUser(
        recipientUid: otherUid,
        kind: NotificationKind.message,
        title: 'New message from ${FirebaseAuthService.displayName}',
        body: trimmed.isNotEmpty
            ? trimmed
            : (audioBase64 != null ? 'Sent a voice note' : 'Sent a photo'),
        dedupeKey: 'msg_${messageDoc.id}',
      );
    } catch (e) {
      throw MessagingException(_friendly(e));
    }
  }

  /// Marks incoming messages read and clears my unread count.
  Future<void> markRead(
    String conversationId,
    List<ChatMessage> messages,
  ) async {
    final uid = myUid;
    final unread = messages
        .where((m) => m.senderId != uid && !m.readBy.contains(uid))
        .toList();
    try {
      final batch = _firestore.batch();
      final conversation = _conversations.doc(conversationId);
      for (final message in unread) {
        batch.update(conversation.collection('messages').doc(message.id), {
          'readBy': FieldValue.arrayUnion([uid]),
        });
      }
      batch.update(conversation, {'unreadCounts.$uid': 0});
      await batch.commit();
    } catch (_) {
      // Read receipts are best-effort; never block the chat on them.
    }
  }

  Future<void> setTyping(String conversationId, bool typing) async {
    try {
      await _conversations.doc(conversationId).update({
        'typing.$myUid': typing,
      });
    } catch (_) {}
  }

  /// Mute is persisted in Firestore (mutedBy) and mirrored locally so the
  /// incoming-message sound can respect it immediately.
  Future<void> setMuted(String conversationId, bool muted) async {
    final uid = myUid;
    await _saveLocalMute(conversationId, muted);
    try {
      await _conversations.doc(conversationId).update({
        'mutedBy': muted
            ? FieldValue.arrayUnion([uid])
            : FieldValue.arrayRemove([uid]),
      });
    } catch (e) {
      throw MessagingException(_friendly(e));
    }
  }

  Future<bool> isMutedLocally(String conversationId) async {
    try {
      final prefs = SharedPreferencesAsync();
      final muted = await prefs.getStringList('$_mutePrefix$myUid') ?? const [];
      return muted.contains(conversationId);
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveLocalMute(String conversationId, bool muted) async {
    try {
      final prefs = SharedPreferencesAsync();
      final key = '$_mutePrefix$myUid';
      final current = [...?await prefs.getStringList(key)];
      if (muted && !current.contains(conversationId)) {
        current.add(conversationId);
      }
      if (!muted) current.remove(conversationId);
      await prefs.setStringList(key, current);
    } catch (_) {}
  }

  String _friendly(Object e) {
    if (e is MessagingException) return e.message;
    if (e is FirebaseException) {
      return switch (e.code) {
        'permission-denied' =>
          'You do not have permission for this conversation.',
        'unavailable' => 'Network unavailable. Check your connection.',
        'not-found' => 'This conversation no longer exists.',
        _ => 'Could not complete that action. Please try again.',
      };
    }
    return 'Could not complete that action. Please try again.';
  }
}
