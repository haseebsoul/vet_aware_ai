import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final profile = _profilePanel(wide);
          final form = _glassForm(context);
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(wide ? AppSpacing.xxxl : AppSpacing.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppMetrics.contentMaxWidth,
                  ),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: profile),
                            const SizedBox(width: AppSpacing.xxxl),
                            Expanded(flex: 6, child: form),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            profile,
                            const SizedBox(height: AppSpacing.xl),
                            form,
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

  Widget _profilePanel(bool wide) {
    return FieldnotePanel(
      background: AppColors.surfaceSoft,
      padding: EdgeInsets.all(wide ? AppSpacing.xxxl : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Join the field guide', number: '03'),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Make room for\nbetter care.',
            style: (wide
                    ? AppTypography.displayLarge
                    : AppTypography.displayMedium)
                .copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Create a home for the little details that help you '
            'care with confidence.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: FieldnoteArtwork(
              icon: Icons.family_restroom_rounded,
              label: 'Pet family illustration',
              size: wide ? 232 : 166,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const FieldnotePill(
            label: 'One profile for every companion',
            background: AppColors.citronWash,
            foreground: AppColors.ink,
            icon: Icons.check_circle_outline_rounded,
          ),
        ],
      ),
    );
  }

  Widget _glassForm(BuildContext context) {
    return FieldnotePanel(
      background: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldnoteEyebrow('New account'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Create your account',
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Join VetAware AI and keep your pets’ care in one place.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _inputField(hint: 'Full name', icon: Icons.person_outline_rounded),
          const SizedBox(height: AppSpacing.sm),
          _inputField(hint: 'Email address', icon: Icons.mail_outline_rounded),
          const SizedBox(height: AppSpacing.sm),
          _inputField(
            hint: 'Password',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          _inputField(
            hint: 'Confirm password',
            icon: Icons.lock_reset_rounded,
            isPassword: true,
          ),
          const SizedBox(height: AppSpacing.md),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: AppColors.cobalt,
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'I agree to the Terms & Privacy Policy',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FieldnoteAction(
            label: 'Sign Up',
            onPressed: () => Navigator.pushReplacementNamed(context, '/home'),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Already have an account? ',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/login'),
                child: Text(
                  'Log In',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.cobaltDeep,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inputField({
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.inkSoft),
      ),
    );
  }
}
