import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../services/messaging_repository.dart';
import '../services/slice5_store.dart' show VoiceNoteLogic;
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';
import 'call_screen.dart';

/// Real-time 1-1 chat: Firestore messages subcollection, read receipts,
/// typing flag, unread clearing, small base64 image attachments,
/// per-chat mute (persisted), incoming-message sound via [SoundService]
/// (respecting mute), and call entry points (signaling not configured —
/// see call_screen.dart). Voice notes record with the `record` package
/// (opus on web, AAC elsewhere, max 60s) and play back with
/// `audioplayers`; audio travels as capped base64 like photos.
class ChatDetailScreen extends StatefulWidget {
  final String conversationId;
  final String otherUid;
  final String otherName;
  final MessagingRepository? repository;

  const ChatDetailScreen({
    super.key,
    required this.conversationId,
    required this.otherUid,
    required this.otherName,
    this.repository,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  late final MessagingRepository _repository =
      widget.repository ?? MessagingRepository();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _typingTimer;
  bool _typingSent = false;
  bool _sending = false;
  bool _muted = false;
  final _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _recordStartedAt;
  Timer? _recordTicker;
  final List<int> _recordBytes = [];
  int _seenMessageCount = -1;

  String get _myUid => _repository.myUid;

  @override
  void initState() {
    super.initState();
    _repository.isMutedLocally(widget.conversationId).then((muted) {
      if (mounted) setState(() => _muted = muted);
    });
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _recordTicker?.cancel();
    unawaited(_recorder.dispose());
    if (_typingSent) {
      unawaited(_repository.setTyping(widget.conversationId, false));
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onInputChanged(String value) {
    final typing = value.trim().isNotEmpty;
    if (typing != _typingSent) {
      _typingSent = typing;
      unawaited(_repository.setTyping(widget.conversationId, typing));
    }
    _typingTimer?.cancel();
    if (typing) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _typingSent = false;
        unawaited(_repository.setTyping(widget.conversationId, false));
      });
    }
  }

  Future<void> _send({String? imageBase64}) async {
    final text = _input.text.trim();
    if ((text.isEmpty && imageBase64 == null) || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    _onInputChanged('');
    try {
      await _repository.sendMessage(
        conversationId: widget.conversationId,
        otherUid: widget.otherUid,
        text: text,
        imageBase64: imageBase64,
      );
    } catch (e) {
      if (mounted) {
        _input.text = text; // don't lose the user's words on failure
        showAppSnack(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attachImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 55,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final encoded = base64Encode(bytes);
      if (encoded.length > 700000) {
        if (mounted) {
          showAppSnack(
            context,
            'That image is still too large after compression. '
            'Try a smaller photo.',
          );
        }
        return;
      }
      await _send(imageBase64: encoded);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not attach that image. Please try again.');
      }
    }
  }

  Future<void> _toggleVoiceNote() async {
    if (_recording) {
      await _stopAndSendVoiceNote();
      return;
    }
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          showAppSnack(
            context,
            'Microphone permission is needed for voice notes. '
            'Allow it in your browser/device settings, then try again.',
          );
        }
        return;
      }
      _recordBytes.clear();
      final stream = await _recorder.startStream(
        RecordConfig(
          encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc,
          bitRate: 32000,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      stream.listen(_recordBytes.addAll);
      _recordStartedAt = DateTime.now();
      setState(() => _recording = true);
      _recordTicker = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted) return;
        final elapsed = DateTime.now()
            .difference(_recordStartedAt!)
            .inMilliseconds;
        if (elapsed >= VoiceNoteLogic.maxSeconds * 1000) {
          unawaited(_stopAndSendVoiceNote());
        } else {
          setState(() {});
        }
      });
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          'Voice recording is unavailable on this device/browser. '
          'Text and photo messages still work.',
        );
      }
    }
  }

  Future<void> _stopAndSendVoiceNote() async {
    _recordTicker?.cancel();
    final started = _recordStartedAt;
    setState(() => _recording = false);
    try {
      await _recorder.stop();
    } catch (_) {}
    // Give the stream a beat to flush final chunks.
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final durationMs = started == null
        ? 0
        : DateTime.now().difference(started).inMilliseconds;
    final encoded = base64Encode(_recordBytes);
    final error = VoiceNoteLogic.validate(
      durationMs: durationMs,
      base64Length: encoded.length,
    );
    if (error != null) {
      if (mounted) showAppSnack(context, error);
      return;
    }
    setState(() => _sending = true);
    try {
      await _repository.sendMessage(
        conversationId: widget.conversationId,
        otherUid: widget.otherUid,
        audioBase64: encoded,
        audioDurationMs: durationMs,
      );
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleMute() async {
    final next = !_muted;
    setState(() => _muted = next);
    try {
      await _repository.setMuted(widget.conversationId, next);
      if (mounted) {
        showAppSnack(
          context,
          next
              ? 'Muted — no sound for new messages in this chat.'
              : 'Unmuted — message sounds are on for this chat.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _muted = !next);
        showAppSnack(context, e.toString());
      }
    }
  }

  void _onMessages(List<ChatMessage> messages) {
    // Read receipts + unread clearing (best-effort in the repository).
    unawaited(_repository.markRead(widget.conversationId, messages));
    // Incoming-message notification + sound, deduped by message ID
    // (persisted, so rebuilds/re-entry/restarts never replay) and
    // respecting per-chat mute + quiet hours inside NotificationService.
    final incoming = messages.where((m) => m.senderId != _myUid).toList();
    if (_seenMessageCount < 0) {
      // First snapshot is history — seed as seen, never sound for it.
      unawaited(
        NotificationService.instance.seedSeen(
          incoming.map((m) => 'msg_${m.id}'),
        ),
      );
    } else if (incoming.isNotEmpty) {
      final latest = incoming.last;
      unawaited(
        NotificationService.instance.notify(
          kind: NotificationKind.message,
          title: 'New message from ${widget.otherName}',
          body: latest.text.isNotEmpty ? latest.text : 'Sent a photo',
          dedupeKey: 'msg_${latest.id}',
          chatMuted: _muted,
        ),
      );
    }
    if (messages.length != _seenMessageCount) {
      _seenMessageCount = messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<ChatConversation?>(
          stream: _repository.watchConversation(widget.conversationId),
          builder: (context, snapshot) {
            final typing = snapshot.data?.otherIsTyping(_myUid) ?? false;
            // Keep the mute toggle in sync with the persisted value.
            final persistedMute = snapshot.data?.isMutedFor(_myUid);
            if (persistedMute != null && persistedMute != _muted) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _muted = persistedMute);
              });
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  typing ? 'Typing…' : 'VetAware messages',
                  style: TextStyle(
                    fontSize: 12,
                    color: typing ? context.accent : AppTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Audio call (signaling not configured)',
            icon: const Icon(Icons.call_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CallScreen(
                  peerName: widget.otherName,
                  kind: CallKind.audio,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Video call (signaling not configured)',
            icon: const Icon(Icons.videocam_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CallScreen(
                  peerName: widget.otherName,
                  kind: CallKind.video,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: _muted ? 'Unmute chat' : 'Mute chat',
            icon: Icon(
              _muted
                  ? Icons.notifications_off_rounded
                  : Icons.notifications_rounded,
            ),
            onPressed: _toggleMute,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _repository.watchMessages(widget.conversationId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                final messages = snapshot.data ?? const [];
                _onMessages(messages);
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'No messages yet. Say hello below.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) => _bubble(messages[i]),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach photo',
                    icon: const Icon(Icons.photo_library_rounded),
                    onPressed: _sending ? null : _attachImage,
                  ),
                  IconButton(
                    tooltip: _recording
                        ? 'Stop and send voice note'
                        : 'Record voice note (max 60s)',
                    icon: Icon(
                      _recording
                          ? Icons.stop_circle_rounded
                          : Icons.mic_rounded,
                    ),
                    color: _recording ? Colors.red : null,
                    onPressed: _sending ? null : _toggleVoiceNote,
                  ),
                  if (_recording)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        VoiceNoteLogic.durationLabel(
                          _recordStartedAt == null
                              ? 0
                              : DateTime.now()
                                    .difference(_recordStartedAt!)
                                    .inMilliseconds,
                        ),
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onChanged: _onInputChanged,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Message…'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : () => _send(),
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(14),
                      minimumSize: const Size(52, 52),
                    ),
                    child: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage message) {
    final mine = message.senderId == _myUid;
    final time = message.createdAt;
    final timeLabel = time == null
        ? 'Sending…'
        : '${time.toLocal().hour.toString().padLeft(2, '0')}:'
              '${time.toLocal().minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? context.accent : AppTheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.imageBase64 != null &&
                message.imageBase64!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  base64Decode(message.imageBase64!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Icon(Icons.broken_image_rounded),
                  ),
                ),
              ),
              if (message.text.isNotEmpty) const SizedBox(height: 8),
            ],
            if (message.audioBase64 != null && message.audioBase64!.isNotEmpty)
              _VoiceNotePlayer(
                audioBase64: message.audioBase64!,
                durationMs: message.audioDurationMs ?? 0,
                mine: mine,
              ),
            if (message.text.isNotEmpty)
              SelectableText(
                message.text,
                style: TextStyle(
                  color: mine ? Colors.white : AppTheme.ink,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeLabel,
                  style: TextStyle(
                    color: mine
                        ? Colors.white.withValues(alpha: 0.75)
                        : AppTheme.muted,
                    fontSize: 11,
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 5),
                  Icon(
                    message.readByOther(_myUid)
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 15,
                    color: message.readByOther(_myUid)
                        ? const Color(0xFF9BE7C4)
                        : Colors.white.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    message.readByOther(_myUid) ? 'Read' : 'Sent',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Play/pause for a base64 voice note.
class _VoiceNotePlayer extends StatefulWidget {
  final String audioBase64;
  final int durationMs;
  final bool mine;
  const _VoiceNotePlayer({
    required this.audioBase64,
    required this.durationMs,
    required this.mine,
  });
  @override
  State<_VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<_VoiceNotePlayer> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _playing = state == PlayerState.playing);
      }
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
      } else {
        await _player.play(BytesSource(base64Decode(widget.audioBase64)));
      }
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not play that voice note.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.mine ? Colors.white : AppTheme.ink;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: _playing ? 'Pause voice note' : 'Play voice note',
          icon: Icon(
            _playing ? Icons.pause_circle_rounded : Icons.play_circle_rounded,
            color: fg,
            size: 34,
          ),
          onPressed: _toggle,
        ),
        // Simple level bars (decorative; duration is the real metadata).
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 14; i++)
              Container(
                width: 3,
                height: 6.0 + ((i * 7 + widget.durationMs ~/ 100) % 14),
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: fg.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Text(
          VoiceNoteLogic.durationLabel(widget.durationMs),
          style: TextStyle(color: fg, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
