import 'package:material_ui/material_ui.dart';

import '../services/firebase_auth_service.dart';
import 'tokens.dart';

/// Miniature app preview used by the theme selector: paints a tiny
/// home screen in [palette] so users see the theme before applying it.
class ThemePreviewCard extends StatelessWidget {
  final VetPalette palette;
  final bool selected;
  final VoidCallback onTap;
  const ThemePreviewCard({
    super.key,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${p.id.label} theme',
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.background,
            borderRadius: BorderRadius.circular(VetTokens.radiusCard),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 2.4 : 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: p.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.pets_rounded,
                      size: 15,
                      color: p.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 9,
                      decoration: BoxDecoration(
                        color: p.ink.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: p.primary,
                      size: 22,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 7,
                      width: 72,
                      decoration: BoxDecoration(
                        color: p.muted.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 7,
                      width: 46,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: p.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Button',
                      style: TextStyle(
                        color: p.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final c in [p.primary, p.accent, p.primarySoft])
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                p.id.label,
                style: TextStyle(
                  color: p.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                p.id.description,
                style: TextStyle(color: p.muted, fontSize: 12, height: 1.35),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar shown top-right on owner screens; opens Profile (Profile is
/// deliberately not a bottom-nav tab).
class ProfileAvatarButton extends StatelessWidget {
  final String? displayName;
  final VoidCallback? onTap;
  const ProfileAvatarButton({super.key, this.displayName, this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = (displayName ?? FirebaseAuthService.displayName).trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return Semantics(
      button: true,
      label: 'Open profile',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap ?? () => Navigator.of(context).pushNamed('/profile'),
        child: CircleAvatar(
          radius: 21,
          backgroundColor: context.palette.primary,
          child: Text(
            initial,
            style: TextStyle(
              color: context.palette.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}

/// Eyebrow + headline section heading in the editorial composition style.
class VetSectionHeading extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const VetSectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: TextStyle(
                  color: context.palette.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
        // Only render the action when it actually does something;
        // a label without a handler would be a dead button.
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}
