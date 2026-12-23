import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/app_preferences.dart';
import '../services/sound_service.dart';
import '../services/firebase_auth_service.dart';
import '../services/health_check_service.dart';
import '../services/local_store.dart';
import '../services/profile_photo_service.dart';

import 'package:image_picker/image_picker.dart';

import '../services/pet_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/logout_button.dart';
import '../widgets/pet_actions.dart';
import '../design_system/motion.dart';

typedef LogoutFn = Future<void> Function();

class ProfileScreen extends StatelessWidget {
  final String? displayName;
  final String? email;
  final LogoutFn? onLogout;
  const ProfileScreen({super.key, this.displayName, this.email, this.onLogout});

  // Unified with every other role via confirmAndLogout (confirm,
  // sign out, clear session state, reset to /landing).
  Future<void> _logout(BuildContext context) =>
      confirmAndLogout(context, onLogout: onLogout);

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
    Future<void>.delayed(const Duration(milliseconds: 350), controller.dispose);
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
            style: TextButton.styleFrom(foregroundColor: Color(0xFFB3261E)),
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
    return ColoredBox(
      color: const Color(0xFFF4F3F0),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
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
                  const Spacer(),
                  // Logout is visible immediately in the header — it
                  // must not be buried at the bottom of a long scroll.
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3261E),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: const Color(0xFFB3261E).withValues(alpha: 0.55),
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    onPressed: () => _logout(context),
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Color(0xFFB3261E),
                      size: 18,
                    ),
                    label: const Text(
                      'Log Out',
                      style: TextStyle(
                        color: Color(0xFFB3261E),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                color: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      _ProfilePhotoAvatar(initials: initials),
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
                color: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: _SettingsIcon(icon: Icons.search_rounded),
                      title: const Text('Search'),
                      subtitle: const Text('Doctors, store, articles, pets'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => Navigator.of(context).pushNamed('/search'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: _SettingsIcon(icon: Icons.bar_chart_rounded),
                      title: const Text('Statistics'),
                      subtitle: const Text('Your records by day, week, month'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
                      ),
                      onTap: () =>
                          Navigator.of(context).pushNamed('/statistics'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: _SettingsIcon(icon: Icons.storefront_rounded),
                      title: const Text('Store'),
                      subtitle: const Text('Catalog, cash on delivery'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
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
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => Navigator.of(context).pushNamed('/doctors'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: _SettingsIcon(icon: Icons.shopping_cart_rounded),
                      title: const Text('Cart'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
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
                        color: Color(0xFF76716C),
                      ),
                      onTap: () =>
                          Navigator.of(context).pushNamed('/care-tools'),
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
                        color: Color(0xFF76716C),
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
                                color: Color(0xFF76716C),
                              ),
                              onTap: () =>
                                  Navigator.of(context)
                                      .pushNamed(switch (role) {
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
                color: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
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
                              color: Color(0xFF76716C),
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
                          color: Color(0xFF76716C),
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
                color: Colors.white,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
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
                        color: Color(0xFF76716C),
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
                        color: Color(0xFF76716C),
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
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => _exportData(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: _SettingsIcon(
                        icon: Icons.delete_outline_rounded,
                      ),
                      title: const Text('Delete account'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => _deleteAccount(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: _SettingsIcon(icon: Icons.lock_outline_rounded),
                      title: const Text('Privacy'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => _info(
                        context,
                        'Privacy',
                        'Your pets are stored in Cloud Firestore under your account (users/{your-id}/pets) and are only accessible when you are signed in as that account. Theme and search preferences stay on this device. VetAware does not sell your data.',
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
                        color: Color(0xFF76716C),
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
                      title: const Text('About VetAware'),
                      subtitle: const Text('Version 1.0.0'),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF76716C),
                      ),
                      onTap: () => _info(
                        context,
                        'About VetAware',
                        'VetAware helps pet owners keep profiles, vaccination records and everyday care guidance in one place.\n\nVersion 1.0.0',
                      ),
                    ),
                  ],
                ),
              ),
            ].scrollRevealed(),
          ),
        ),
      ),
    );
  }
}

/// Pastel circular icon for settings tiles.
class _SettingsIcon extends StatelessWidget {
  final IconData icon;
  const _SettingsIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    const pastels = [
      Color(0xFFDCD1ED),
      Color(0xFFC8DFDC),
      Color(0xFFF8E5A5),
      Color(0xFFB9C6E3),
    ];
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: pastels[icon.codePoint % pastels.length],
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 19, color: Color(0xFF282828)),
    );
  }
}

/// Profile photo with upload: tap to choose camera/gallery; the saved
/// photo drives every avatar icon via [ProfilePhotoService.photo].
class _ProfilePhotoAvatar extends StatelessWidget {
  final String initials;
  const _ProfilePhotoAvatar({required this.initials});

  Future<void> _pick(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Profile photo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Take a photo'),
                onTap: () => Navigator.pop(sheet, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(sheet, ImageSource.gallery),
              ),
              if (ProfilePhotoService.photo.value != null)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFB3261E),
                  ),
                  title: const Text('Remove photo'),
                  onTap: () async {
                    Navigator.pop(sheet);
                    await ProfilePhotoService.remove();
                  },
                ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !context.mounted) return;
    try {
      final saved = await ProfilePhotoService.pickAndSave(source);
      if (saved && context.mounted) {
        showSnack(
          context,
          'Profile photo saved — it now shows on your profile icon.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Profile photo could not be saved. $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ProfilePhotoService.ensureLoaded();
    return ValueListenableBuilder<String?>(
      valueListenable: ProfilePhotoService.photo,
      builder: (context, photo, _) => InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _pick(context),
        child: Stack(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: const Color(0xFF713C4D),
              backgroundImage: photo != null && photo.isNotEmpty
                  ? MemoryImage(base64Decode(photo))
                  : null,
              child: photo == null || photo.isEmpty
                  ? Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF171717),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.photo_camera_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
