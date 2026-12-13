import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xl,
                wide ? AppSpacing.xxxl : AppSpacing.lg,
                AppSpacing.xxxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppMetrics.contentMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldnoteHeading(
                        eyebrow: 'Account workspace',
                        number: '08',
                        title: 'My Profile',
                        subtitle: 'Your details and preferences, organized in one place.',
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 4, child: _identityPanel()),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(flex: 6, child: _settingsPanel(context)),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _identityPanel(),
                            const SizedBox(height: AppSpacing.lg),
                            _settingsPanel(context),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _identityPanel() {
    return FieldnotePanel(
      background: AppColors.surfaceSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Account identity'),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: AppColors.citron,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 6),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.person_rounded,
                color: AppColors.ink,
                size: 52,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Column(
              children: [
                Text(
                  'Haseeb',
                  style: AppTypography.headlineMedium.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Pet parent',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          _identityLine(Icons.mail_outline_rounded, 'Email', 'Not added'),
          const SizedBox(height: AppSpacing.md),
          _identityLine(Icons.pets_rounded, 'Companions', 'Your care circle'),
        ],
      ),
    );
  }

  Widget _identityLine(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.cobalt, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
              Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _settingsPanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account settings',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 560 ? 2 : 1;
            return GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: columns == 2 ? 1.8 : 3.0,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                _SettingCard(
                  icon: Icons.person_outline_rounded,
                  title: 'Personal information',
                  detail: 'Name and contact details',
                ),
                _SettingCard(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  detail: 'Care reminders and updates',
                ),
                _SettingCard(
                  icon: Icons.lock_outline_rounded,
                  title: 'Privacy & security',
                  detail: 'Your account preferences',
                ),
                _SettingCard(
                  icon: Icons.help_outline_rounded,
                  title: 'Help centre',
                  detail: 'Guidance and support',
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        FieldnotePanel(
          background: AppColors.surface,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const Icon(
                Icons.logout_rounded,
                color: AppColors.danger,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Sign out of VetAware',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/welcome',
                  (route) => false,
                ),
                child: Text(
                  'Log Out',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _SettingCard({
    required this.icon,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return FieldnotePanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.cobaltWash,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, color: AppColors.cobaltDeep),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
