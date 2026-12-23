import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/role_guard.dart';
import '../widgets/vetaware_brand_mark.dart';

/// Welcome: the universal entry screen at `/`. Full-bleed pet photo
/// over the top half of the screen with a gradient scrim, an
/// overlapping ivory sheet carrying a large editorial headline,
/// compact feature rows, the owner/doctor registration choices and
/// sign-in. A fresh visitor always sees this first — even with a
/// persisted Firebase session, which only adds an explicit
/// "Continue as …" choice; nobody is auto-entered into a dashboard.
/// After an explicit login/register/Continue, the route guard
/// redirects this entry to the account's role home on refresh.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Photo occupies roughly the top 55% on tall phones; keep a sensible
    // band on short screens so the sheet content stays reachable.
    final photoHeight = (size.height * 0.55).clamp(340.0, 520.0);
    const overlap = 36.0;
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            // Full-bleed photo header.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: photoHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/tip_exercise.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: context.accentSoft,
                      child: Icon(
                        Icons.pets_rounded,
                        size: 72,
                        color: context.accentDeep,
                      ),
                    ),
                  ),
                  // Gradient scrim: legible brand pill up top, photo
                  // dissolving into the ivory sheet at the bottom.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.28),
                          Colors.transparent,
                          Colors.transparent,
                          context.palette.background.withValues(alpha: 0.55),
                        ],
                        stops: const [0, 0.32, 0.72, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.viewPaddingOf(context).top + 16,
                    left: AppTheme.screenPadding,
                    child: _BrandPill(),
                  ),
                  Positioned(
                    left: AppTheme.screenPadding,
                    bottom: overlap + 18,
                    child: _PhotoChip(
                      icon: Icons.favorite_rounded,
                      label: 'Profiles · Vaccines · Care checks',
                    ),
                  ),
                ],
              ),
            ),
            // Overlapping ivory sheet.
            Padding(
              padding: EdgeInsets.only(top: photoHeight - overlap),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.palette.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.screenPadding,
                  26,
                  AppTheme.screenPadding,
                  20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'PET CARE, SIMPLIFIED',
                      style: TextStyle(
                        color: context.accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Care for your pet,\nwith confidence.',
                      style: TextStyle(
                        color: context.palette.ink,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        height: 1.08,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Keep pet profiles, vaccination records and everyday '
                      'care guidance in one calm place.',
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const _FeatureRow(
                      icon: Icons.pets_rounded,
                      text: 'Profiles for every pet you love',
                    ),
                    const _FeatureRow(
                      icon: Icons.vaccines_rounded,
                      text: 'Vaccination records and due dates',
                    ),
                    const _FeatureRow(
                      icon: Icons.medical_services_rounded,
                      text: 'Guided health check with clear next steps',
                      last: true,
                    ),
                    const SizedBox(height: 22),
                    const _ContinueChoice(),
                    Text(
                      'I AM JOINING AS',
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Registration choices: pet owner or doctor only.
                    // There is deliberately no admin choice — admin is
                    // granted by an existing admin / Firebase console.
                    Row(
                      children: [
                        Expanded(
                          child: _JoinChoice(
                            icon: Icons.pets_rounded,
                            title: 'Pet owner',
                            subtitle: 'Care for my pets',
                            semanticsLabel: 'Register as pet owner',
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/signup',
                              arguments: 'owner',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _JoinChoice(
                            icon: Icons.medical_services_rounded,
                            title: 'Doctor',
                            subtitle: 'Care for patients',
                            semanticsLabel: 'Register as doctor',
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/signup',
                              arguments: 'doctor',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: 'Get Started',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => Navigator.pushNamed(
                        context,
                        '/signup',
                        arguments: 'owner',
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/login'),
                      child: const Text('I already have an account'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted brand pill floating over the photo.
class _BrandPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VetAwareBrandMark(size: 34),
              SizedBox(width: 10),
              Text(
                'VetAware AI',
                style: TextStyle(
                  color: context.palette.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small frosted chip sitting on the photo just above the sheet edge.
class _PhotoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _PhotoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explicit Continue for a restored session. Shown only when an
/// account is signed in but has not explicitly entered in this
/// session flow yet; tapping it is the choice that enters the
/// role dashboard (and enables refresh persistence from then on).
/// The sign-in/register choices below remain for using a different
/// account.
class _ContinueChoice extends StatelessWidget {
  const _ContinueChoice();

  @override
  Widget build(BuildContext context) {
    final scope = GuardSessionScope.of(context);
    final session = scope?.session;
    if (scope == null ||
        session == null ||
        !session.signedIn ||
        session.entered) {
      return const SizedBox.shrink();
    }
    final roleLabel = switch (session.role) {
      'doctor' => 'Doctor',
      'admin' => 'Admin',
      'clinic' => 'Clinic',
      'shelter' => 'Shelter',
      'vendor' => 'Vendor',
      _ => 'Pet owner',
    };
    final label = session.label?.trim() ?? '';
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.primary.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label.isEmpty ? 'Welcome back' : 'Welcome back, $label',
              style: TextStyle(
                color: p.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'You are signed in as $roleLabel. Continue to your '
              'dashboard, or sign in / register below to use a '
              'different account.',
              style: TextStyle(color: p.muted, fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Continue as $roleLabel',
              icon: Icons.arrow_forward_rounded,
              onPressed: scope.onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

/// Owner / Doctor registration choice on the welcome sheet. Tapping
/// opens sign-up with that role preselected (still changeable there).
class _JoinChoice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String semanticsLabel;
  final VoidCallback onTap;
  const _JoinChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: p.fieldFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.border, width: 1.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: p.primary, size: 26),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool last;
  const _FeatureRow({
    required this.icon,
    required this.text,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: context.palette.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: context.accentDeep),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: context.palette.ink,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
