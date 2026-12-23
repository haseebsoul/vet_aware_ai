import 'package:material_ui/material_ui.dart';

import '../design_system/tokens.dart';
import '../services/app_preferences.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';

/// Shared log-out flow for every role (owner home, doctor home/profile;
/// Profile keeps its own copy of the same steps): confirm first, then
/// sign out, clear this session's in-memory/local state so the next
/// account on the device cannot see it, and reset navigation to the
/// landing screen with no back stack into the signed-in shell.
///
/// [onLogout] is a test seam mirroring `ProfileScreen.onLogout`.
Future<void> confirmAndLogout(
  BuildContext context, {
  Future<void> Function()? onLogout,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text(
        'You will need to sign in again to see your account on this device.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(foregroundColor: context.palette.danger),
          child: const Text('Log Out'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    if (onLogout != null) {
      await onLogout();
    } else {
      await FirebaseAuthService.signOut();
    }
    AppPreferences.clearSessionLocalState();
    LocalStore.clearSessionLocalState();
    if (context.mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/landing', (route) => false);
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(FirebaseAuthService.friendlyError(e))),
        );
    }
  }
}

/// White circle log-out action for the pastel home headers (both roles).
class LogoutCircleButton extends StatelessWidget {
  final Future<void> Function()? onLogout;
  const LogoutCircleButton({super.key, this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log out',
      child: Tooltip(
        message: 'Log out',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => confirmAndLogout(context, onLogout: onLogout),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF713C4D),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFC8DFDC), width: 2),
            ),
            child: const Icon(
              Icons.logout_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width log-out row for profile tabs (white card, danger icon).
class LogoutCard extends StatelessWidget {
  final Future<void> Function()? onLogout;
  const LogoutCard({super.key, this.onLogout});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: 'Log out',
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
        onTap: () => confirmAndLogout(context, onLogout: onLogout),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(VetTokens.radiusCard),
            border: Border.all(color: p.border.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 22, color: p.danger),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Log out',
                      style: TextStyle(
                        color: p.danger,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Sign out and clear this session on this device',
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}
