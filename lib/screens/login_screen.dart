import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../widgets/fieldnote_widgets.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppMetrics.wideBreakpoint ||
              MediaQuery.sizeOf(context).width >= AppMetrics.wideBreakpoint;
          final visual = _visual(wide);
          final entry = _entry(context);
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
                            Expanded(child: visual),
                            const SizedBox(width: AppSpacing.xxxl),
                            Expanded(child: entry),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            visual,
                            const SizedBox(height: AppSpacing.xl),
                            entry,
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

  Widget _visual(bool wide) {
    return FieldnotePanel(
      background: AppColors.surfaceSoft,
      padding: EdgeInsets.all(wide ? AppSpacing.xxxl : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldnoteEyebrow('Your care journey starts here'),
          const SizedBox(height: AppSpacing.md),
          Text(
            'A little more\npeace of mind.',
            style: (wide
                    ? AppTypography.displayLarge
                    : AppTypography.displayMedium)
                .copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Keep the important details close, from daily routines '
            'to the next health check.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: FieldnoteArtwork(
              icon: Icons.health_and_safety_rounded,
              label: 'Pet health and safety illustration',
              size: wide ? 250 : 180,
            ),
          ),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldnoteEyebrow('Welcome back', number: '02'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Your account,\nyour companions.',
          style: AppTypography.displaySmall.copyWith(
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Continue to your personal pet-care space.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FieldnoteAction(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => _openLoginSheet(context),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Text(
            'Secure, simple, and centred on your pet.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }

  void _openLoginSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.xl),
        ),
      ),
      builder: (context) => const _LoginSheet(),
    );
  }
}

class _LoginSheet extends StatelessWidget {
  const _LoginSheet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                  const FieldnoteEyebrow('Sign in to VetAware'),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Welcome back.',
                    style: AppTypography.displaySmall.copyWith(
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Sign in or create an account to continue.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(child: _socialButton(Icons.g_mobiledata, 'Google')),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _socialButton(Icons.facebook, 'Facebook')),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _socialButton(Icons.apple, 'Apple')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text(
                          'OR USE EMAIL',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _inputField(
                    hint: 'Email address',
                    icon: Icons.mail_outline_rounded,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _inputField(
                    hint: 'Password',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FieldnoteAction(
                    label: 'Sign In',
                    onPressed: () {
                      final NavigatorState navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.pushReplacementNamed('/home');
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        "Don't have an account? ",
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final NavigatorState navigator = Navigator.of(context);
                          navigator.pop();
                          navigator.pushNamed('/signup');
                        },
                        child: Text(
                          'Sign Up',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.cobaltDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _socialButton(IconData icon, String label) {
    return OutlinedButton(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, AppMetrics.buttonHeightLarge),
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.ink,
              ),
            ),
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
