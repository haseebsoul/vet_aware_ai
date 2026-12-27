import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum CallKind { audio, video }

/// Calling is not available yet: no call-signaling provider
/// (WebRTC/Twilio/etc.) is configured in this build, so no call is
/// placed or received. Entry points that would fake a call have been
/// removed; this screen remains as the honest unavailable state for
/// any deep link, and points people back to messaging.
class CallScreen extends StatelessWidget {
  final String peerName;
  final CallKind kind;
  const CallScreen({
    super.key,
    required this.peerName,
    this.kind = CallKind.video,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                child: Text(
                  peerName.trim().isEmpty
                      ? '?'
                      : peerName.trim()[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                peerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${kind == CallKind.video ? 'Video' : 'Audio'} calling '
                'is not yet available in VetAware. No call has been '
                'placed — please continue by message for now.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xD9FFFFFF),
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.chat_bubble_rounded),
                label: const Text('Back to messages'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
