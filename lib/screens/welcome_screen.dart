import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/vetaware_brand_mark.dart';

/// Welcome: full-bleed pet photo over the top half of the screen with a
/// gradient scrim, an overlapping ivory sheet carrying a large editorial
/// headline, compact feature rows and the burgundy pill CTA.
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
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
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
                    AppButton(
                      label: 'Get Started',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => Navigator.pushNamed(context, '/signup'),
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
