import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';

enum CallKind { audio, video }

/// Audio/video call UI.
///
/// Honest state: call signaling (WebRTC/Twilio/etc.) is NOT configured in
/// this build, so no real call is placed or received. The screen is a
/// functional UI preview — controls toggle real local state and the
/// timer runs — and it is labelled as such throughout. Wire a signaling
/// provider behind this screen to make calls live.
class CallScreen extends StatefulWidget {
  final String peerName;
  final CallKind kind;
  const CallScreen({
    super.key,
    required this.peerName,
    this.kind = CallKind.video,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late bool _videoOn = widget.kind == CallKind.video;
  bool _muted = false;
  bool _speaker = false;
  bool _frontCamera = true;
  Duration _elapsed = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerLabel {
    final minutes = _elapsed.inMinutes.toString().padLeft(2, '0');
    final seconds = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _unavailable(String feature) => showAppSnack(
    context,
    '$feature needs call signaling, which is not configured in this build '
    '— no real call is connected.',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppTheme.warningSoft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Text(
                'Call signaling not configured / unverified — UI preview '
                'only, no call is placed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.warning,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Remote "video" area.
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.primary, AppTheme.primaryDark],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 52,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          child: Text(
                            widget.peerName.trim().isEmpty
                                ? '?'
                                : widget.peerName.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          widget.peerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _videoOn
                              ? 'Video preview · $_timerLabel'
                              : 'Audio preview · $_timerLabel',
                          style: const TextStyle(
                            color: Color(0xD9FFFFFF),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (_muted) ...[
                          const SizedBox(height: 10),
                          const Chip(
                            avatar: Icon(Icons.mic_off_rounded, size: 16),
                            label: Text('You are muted'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Local preview tile.
                  if (_videoOn)
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Container(
                        width: 96,
                        height: 132,
                        decoration: BoxDecoration(
                          color: AppTheme.ink.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.videocam_rounded,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _frontCamera ? 'Front camera' : 'Back camera',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Text(
                              '(preview only)',
                              style: TextStyle(
                                color: Color(0xB3FFFFFF),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _control(
                    icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: _muted ? 'Unmute' : 'Mute',
                    active: _muted,
                    onPressed: () => setState(() => _muted = !_muted),
                  ),
                  _control(
                    icon: _videoOn
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    label: _videoOn ? 'Video off' : 'Video on',
                    active: !_videoOn,
                    onPressed: () => setState(() => _videoOn = !_videoOn),
                  ),
                  _control(
                    icon: Icons.cameraswitch_rounded,
                    label: 'Flip',
                    active: false,
                    onPressed: _videoOn
                        ? () => setState(() => _frontCamera = !_frontCamera)
                        : () => _unavailable('Camera flip'),
                  ),
                  _control(
                    icon: _speaker
                        ? Icons.volume_up_rounded
                        : Icons.volume_down_rounded,
                    label: 'Speaker',
                    active: _speaker,
                    onPressed: () => setState(() => _speaker = !_speaker),
                  ),
                  _control(
                    icon: Icons.call_end_rounded,
                    label: 'End',
                    active: false,
                    danger: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _control({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onPressed,
    bool danger = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            label: label,
            child: Material(
              color: danger
                  ? AppTheme.danger
                  : active
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.16),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Icon(
                    icon,
                    color: danger
                        ? Colors.white
                        : active
                        ? AppTheme.primaryDark
                        : Colors.white,
                    size: 25,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
