import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/app_preferences.dart';
import '../services/sound_service.dart';
import '../services/firebase_auth_service.dart';
import '../services/health_check_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_actions.dart';
import '../design_system/motion.dart';

typedef LogoutFn = Future<void> Function();

class ProfileScreen extends StatelessWidget {
  final String? displayName;
  final String? email;
  final LogoutFn? onLogout;
  const ProfileScreen({super.key, this.displayName, this.email, this.onLogout});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to see your pets on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: context.palette.danger,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      if (onLogout != null) {
        await onLogout!();
      } else {
        await FirebaseAuthService.signOut();
      }
      AppPreferences.clearSessionLocalState();
      // Drop this account's cart/orders/appointments from memory so
      // the next account on this device cannot see them. The stored
      // records stay under this UID's namespace.
      LocalStore.clearSessionLocalState();
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/landing', (route) => false);
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, FirebaseAuthService.friendlyError(e));
      }
    }
  }

  /// SRS FR-065/F059 support: ticket saved under the user's own account.
  Future<void> _support(BuildContext context) async {
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Contact support'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Describe your issue…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Send ticket'),
          ),
        ],
      ),
    );
    if (message == null || message.isEmpty || !context.mounted) return;
    final uid = FirebaseAuthService.uid;
    if (uid == null) {
      showSnack(context, 'Sign in to contact support.');
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('supportTickets')
          .add({
            'message': message,
            'status': 'open',
            'createdAt': FieldValue.serverTimestamp(),
          });
      if (context.mounted) {
        showSnack(
          context,
          'Support ticket saved to your account. There is no in-app reply inbox yet.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, FirebaseAuthService.friendlyError(e));
      }
    }
  }

  /// SRS FR-069/F074: export own profile + pets as JSON (copied).
  Future<void> _exportData(BuildContext context) async {
    try {
      final pets = FirebaseAuthService.isSignedIn
          ? await PetRepository.instance.getPetsOnce()
          : const [];
      final payload = {
        'exportedAt': DateTime.now().toIso8601String(),
        'displayName': displayName ?? FirebaseAuthService.displayName,
        'email': email ?? FirebaseAuthService.email,
        'pets': [for (final p in pets) p.toMap()],
      };
      await Clipboard.setData(
        ClipboardData(
          text: const JsonEncoder.withIndent('  ').convert(payload),
        ),
      );
      if (context.mounted) {
        showSnack(
          context,
          'Your data (${pets.length} pets) was copied as JSON — paste it anywhere to save.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, FirebaseAuthService.friendlyError(e));
      }
    }
  }

  /// SRS FR-069/F075: delete profile doc + auth account (reauth may be
  /// required by Firebase; that state is reported honestly).
  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your VetAware account and profile. '
          'Pet records under your account will no longer be accessible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: context.palette.danger,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final uid = FirebaseAuthService.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      }
      await FirebaseAuthService.currentUser?.delete();
      AppPreferences.clearSessionLocalState();
      LocalStore.clearSessionLocalState();
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/landing', (route) => false);
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(
          context,
          'Could not delete: ${FirebaseAuthService.friendlyError(e)} '
          'You may need to sign in again first, then retry.',
        );
      }
    }
  }

  void _info(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = displayName ?? FirebaseAuthService.displayName;
    final mail = email ?? FirebaseAuthService.email;
    final initials = name.trim().isEmpty
        ? 'P'
        : name
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((w) => w[0])
              .join()
              .toUpperCase();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          16,
          AppTheme.screenPadding,
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (Navigator.of(context).canPop()) ...[
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  'Profile',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: context.accent,
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mail.isEmpty ? 'No email on account' : mail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text('Explore', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.search_rounded),
                    title: const Text('Search'),
                    subtitle: const Text('Doctors, store, articles, pets'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/search'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.storefront_rounded),
                    title: const Text('Store'),
                    subtitle: const Text('Catalog, cash on delivery'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/store'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(
                      icon: Icons.medical_services_rounded,
                    ),
                    title: const Text('Doctors & vets'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/doctors'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.shopping_cart_rounded),
                    title: const Text('Cart'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/cart'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.medication_rounded),
                    title: const Text('Care tools'),
                    subtitle: const Text(
                      'Medications, family sharing, emergency QR, Lost & Found',
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/care-tools'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.rate_review_rounded),
                    title: const Text('Reviews'),
                    subtitle: const Text(
                      'Rate a doctor after a completed visit',
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => Navigator.of(context).pushNamed('/reviews'),
                  ),
                  // Role-gated workspaces (also enforced in-screen/rules).
                  FutureBuilder<String>(
                    future: FirebaseAuthService.fetchRoleValue(),
                    builder: (context, snap) {
                      final role = snap.data ?? 'owner';
                      if (![
                        'doctor',
                        'admin',
                        'clinic',
                        'shelter',
                        'vendor',
                      ].contains(role)) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        children: [
                          const Divider(height: 1),
                          ListTile(
                            leading: _SettingsIcon(
                              icon: role == 'admin'
                                  ? Icons.admin_panel_settings_rounded
                                  : Icons.dashboard_rounded,
                            ),
                            title: Text(switch (role) {
                              'admin' => 'Admin dashboard',
                              'clinic' => 'Clinic workspace',
                              'shelter' => 'Shelter workspace',
                              'vendor' => 'Vendor workspace',
                              _ => 'Doctor dashboard',
                            }),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: context.palette.muted,
                            ),
                            onTap: () =>
                                Navigator.of(context).pushNamed(switch (role) {
                                  'admin' => '/admin',
                                  'clinic' => '/clinic-workspace',
                                  'shelter' => '/shelter-workspace',
                                  'vendor' => '/vendor-workspace',
                                  _ => '/doctor-dashboard',
                                }),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text(
              'Appearance & sound',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ValueListenableBuilder<VetThemeId>(
                    valueListenable: AppPreferences.theme,
                    builder: (context, current, _) => ListTile(
                      leading: _SettingsIcon(icon: Icons.palette_rounded),
                      title: const Text('Theme'),
                      subtitle: Text(current.label),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final c in [
                            current.palette.primary,
                            current.palette.accent,
                            current.palette.primarySoft,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: CircleAvatar(
                                radius: 8,
                                backgroundColor: c,
                              ),
                            ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: context.palette.muted,
                          ),
                        ],
                      ),
                      onTap: () =>
                          Navigator.of(context).pushNamed('/theme-settings'),
                    ),
                  ),
                  const Divider(height: 1),
                  ValueListenableBuilder<SoundProfile>(
                    valueListenable: AppPreferences.soundProfile,
                    builder: (context, profile, _) => ListTile(
                      leading: _SettingsIcon(icon: Icons.volume_up_rounded),
                      title: const Text('Sound & haptics'),
                      subtitle: Text(profile.label),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: context.palette.muted,
                      ),
                      onTap: () =>
                          Navigator.of(context).pushNamed('/sound-settings'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text('Settings', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: AppPreferences.notificationsEnabled,
                    builder: (context, enabled, _) => SwitchListTile(
                      title: const Text('Care reminders'),
                      subtitle: const Text(
                        'Master switch for notification sounds.',
                      ),
                      value: enabled,
                      onChanged: (v) => AppPreferences.setNotifications(v),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.notifications_rounded),
                    title: const Text('Notifications'),
                    subtitle: const Text('Inbox, categories & quiet hours'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () =>
                        Navigator.of(context).pushNamed('/notifications'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.search_off_rounded),
                    title: const Text('Clear saved pet search'),
                    onTap: () async {
                      final uid = FirebaseAuthService.uid;
                      if (uid != null) {
                        await AppPreferences.clearLastPetSearch(uid);
                      }
                      if (context.mounted) {
                        showSnack(
                          context,
                          uid != null ? 'Saved search cleared.' : 'No saved search — searches are only saved when signed in.',
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.support_agent_rounded),
                    title: const Text('Contact support'),
                    subtitle: const Text('Send a support ticket'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _support(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.download_rounded),
                    title: const Text('Export my data'),
                    subtitle: const Text('Copy profile + pets as JSON'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _exportData(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.delete_outline_rounded),
                    title: const Text('Delete account'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _deleteAccount(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.lock_outline_rounded),
                    title: const Text('Privacy'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _info(
                      context,
                      'Privacy',
                      'Your pets are stored in Cloud Firestore under your account (users/{your-id}/pets) and are only accessible when you are signed in as that account. Theme and search preferences stay on this device. VetAware AI does not sell your data.',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(
                      icon: Icons.medical_services_outlined,
                    ),
                    title: const Text('About the health check'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _info(
                      context,
                      'About the health check',
                      '${HealthCheckService.disclaimer}\n\nEmergency signs always escalate to immediate veterinary care. No medication or dosage is ever recommended.',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: _SettingsIcon(icon: Icons.info_outline_rounded),
                    title: const Text('About VetAware AI'),
                    subtitle: const Text('Version 1.0.0'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
                    onTap: () => _info(
                      context,
                      'About VetAware AI',
                      'VetAware AI helps pet owners keep profiles, vaccination records and everyday care guidance in one place.\n\nVersion 1.0.0',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            PressScale(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.palette.danger,
                  backgroundColor: context.palette.surface,
                  side: BorderSide(
                    color: context.palette.danger.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                ),
                onPressed: () => _logout(context),
                icon: Icon(Icons.logout_rounded, color: context.palette.danger),
                label: Text(
                  'Log Out',
                  style: TextStyle(color: context.palette.danger),
                ),
              ),
            ),
          ].scrollRevealed(),
        ),
      ),
    );
  }
}

/// Burgundy-tinted circular icon for settings tiles.
class _SettingsIcon extends StatelessWidget {
  final IconData icon;
  const _SettingsIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: context.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 19, color: context.accentDeep),
    );
  }
}
