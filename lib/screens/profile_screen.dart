import 'package:flutter/material.dart';
import '../widgets/vetaware_ui.dart';

import '../theme/app_theme.dart';
import '../services/firebase_auth_service.dart';
import '../services/veterinarian_repository.dart';
import '../models/veterinarian.dart';
import 'dart:async';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuthService.currentUser;

    return VetAwareUiScope(child: Scaffold(
      backgroundColor: AppTheme.lightBackground,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR ACCOUNT',
                style: TextStyle(
                  color: AppTheme.teal,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'My Profile',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 21),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.paper,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.forest.withValues(alpha: 0.045),
                      blurRadius: 20,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppTheme.sageBorder,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/user_avatar.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? 'Pet Owner',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkText,
                              letterSpacing: -0.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.greyText,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.sage,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'PET PARENT',
                              style: TextStyle(
                                color: AppTheme.emerald,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 27),
              const Text(
                'Account & preferences',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              _settingsTile(
                icon: Icons.person_outline_rounded,
                title: 'Personal Information',
                subtitle: 'Your profile details',
                onTap: () => Navigator.pushNamed(context, '/edit-profile'),
              ),
              const SizedBox(height: 10),
              _settingsTile(
                icon: Icons.pets_rounded,
                title: 'My Pets',
                subtitle: 'Your registered companions',
                onTap: () => Navigator.pushNamed(context, '/pets'),
              ),
              const SizedBox(height: 10),
              _settingsTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Reminders and updates',
                onTap: () => Navigator.pushNamed(context, '/reminders'),
              ),
              const SizedBox(height: 10),
              _settingsTile(icon: Icons.search_rounded, title: 'Find a Veterinarian', subtitle: 'Verified providers and availability', onTap: () => Navigator.pushNamed(context, '/find-vet')),
              const SizedBox(height: 10),
              _settingsTile(icon: Icons.medical_information_outlined, title: 'Veterinarian application', subtitle: 'Apply for provider review', onTap: () => Navigator.pushNamed(context, '/vet-application')),
              const SizedBox(height: 10),
              _settingsTile(icon: Icons.lock_reset_outlined, title: 'Reset password', subtitle: 'Send a password reset email', onTap: () => _resetPassword(context)),
              const SizedBox(height: 10),
              StreamBuilder<Veterinarian?>(stream: VeterinarianRepository.instance.watchMyProvider(), builder: (context, snapshot) => snapshot.data == null ? const SizedBox.shrink() : _settingsTile(icon: Icons.local_hospital_outlined, title: 'Vet Dashboard', subtitle: 'Manage clinic availability and requests', onTap: () => Navigator.pushNamed(context, '/vet-dashboard'))),
              const SizedBox(height: 28),
              const Text(
                'SESSION',
                style: TextStyle(
                  color: AppTheme.greyText,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await FirebaseAuthService.signOut();
                      if (!context.mounted) return;
                      Navigator.pushNamedAndRemoveUntil(context, '/welcome', (route) => false);
                    } catch (_) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not sign out. Please try again.')));
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, size: 19),
                  label: const Text('Log Out'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.claySoft,
                    foregroundColor: AppTheme.clay,
                    side: BorderSide(color: AppTheme.clay.withValues(alpha: 0.28)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppTheme.sage,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.emerald, size: 20),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppTheme.greyText),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.greyText, size: 21),
        ],
      ),
      ),
    );
  }

  Future<void> _resetPassword(BuildContext context) async {
    final email = userEmail;
    try {
      await FirebaseAuthService.sendPasswordReset(email);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('If an account uses that email, a password reset message will be sent.')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ArgumentError ? e.toString().replaceFirst('Invalid argument(s): ', '') : 'Could not send a reset email. Check your connection and try again.')));
    }
  }

  String get userEmail => FirebaseAuthService.currentUser?.email ?? '';
}
