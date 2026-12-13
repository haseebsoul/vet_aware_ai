import 'dart:ui' show Radius, Size;
import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/pet_login.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.ink.withValues(alpha: 0.12),
                  AppColors.ink.withValues(alpha: 0.28),
                  AppColors.ink.withValues(alpha: 0.92),
                ],
                stops: const [0, 0.48, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: AppMetrics.avatarMedium,
                        height: AppMetrics.avatarMedium,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: const Icon(
                          Icons.pets_rounded,
                          color: AppColors.primary,
                          size: AppMetrics.iconBrand,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'VetAware AI',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'Care starts\nwith knowing.',
                    style: AppTypography.displayMedium.copyWith(
                      color: AppColors.surface,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Keep your pet’s everyday health, care notes, '
                    'and important moments together.',
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _openLoginSheet(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.primaryStrong,
                        minimumSize: const Size(
                          0,
                          AppMetrics.buttonHeightLarge,
                        ),
                      ),
                      child: const Text('Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openLoginSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.transparent,
      barrierColor: AppColors.ink.withValues(alpha: 0.48),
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
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.dialog),
          ),
          border: const Border(
            top: BorderSide(color: AppColors.border),
            left: BorderSide(color: AppColors.border),
            right: BorderSide(color: AppColors.border),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppMetrics.avatarMedium,
                  height: AppSpacing.xxs,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Welcome back',
                textAlign: TextAlign.center,
                style: AppTypography.headlineLarge.copyWith(
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sign in or create an account to continue.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _socialButton(icon: Icons.g_mobiledata),
                  const SizedBox(width: AppSpacing.md),
                  _socialButton(
                    icon: Icons.facebook,
                    color: AppColors.info,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _socialButton(icon: Icons.apple),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      'OR USE EMAIL',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _inputField(
                hint: 'Email address',
                icon: Icons.mail_outline_rounded,
              ),
              const SizedBox(height: AppSpacing.md),
              _inputField(
                hint: 'Password',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final NavigatorState navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.pushReplacementNamed('/home');
                  },
                  child: const Text('Sign in'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      final NavigatorState navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.pushNamed('/signup');
                    },
                    child: const Text('Sign up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _socialButton({
    required IconData icon,
    Color color = AppColors.ink,
  }) {
    return Container(
      width: AppMetrics.avatarLarge * 0.64,
      height: AppMetrics.avatarLarge * 0.64,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, color: color, size: AppMetrics.iconLarge),
    );
  }

  Widget _inputField({
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return TextField(
      obscureText: isPassword,
      style: AppTypography.bodyLarge.copyWith(color: AppColors.ink),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.iconMuted),
      ),
    );
  }
}
