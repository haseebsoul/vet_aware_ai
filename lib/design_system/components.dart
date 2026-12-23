import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../services/firebase_auth_service.dart';
import '../services/profile_photo_service.dart';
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
    ProfilePhotoService.ensureLoaded();
    final name = (displayName ?? FirebaseAuthService.displayName).trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return Semantics(
      button: true,
      label: 'Open profile',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap ?? () => Navigator.of(context).pushNamed('/profile'),
        child: ValueListenableBuilder<String?>(
          valueListenable: ProfilePhotoService.photo,
          builder: (context, photo, _) => Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFF713C4D),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFC8DFDC), width: 2),
            ),
            child: photo != null && photo.isNotEmpty
                ? Image.memory(
                    base64Decode(photo),
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                  )
                : Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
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

/// ---------------------------------------------------------------------------
/// Pastel reference components (primary mockup): white rounded cards on a
/// #F4F3F0 ground, lavender/mint/yellow/blue pastel fills, charcoal pill
/// and circle actions, italic welcome. Colours come from [VetPalette] so
/// the dark theme gets muted variants instead of raw pastels.
/// ---------------------------------------------------------------------------

/// White circular icon button (menu / settings / back in the reference).
class CircleActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  const CircleActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF171717),
              shape: BoxShape.circle,
              border: Border.all(color: p.border.withValues(alpha: 0.6)),
            ),
            child: Icon(icon, size: 20, color: p.ink),
          ),
        ),
      ),
    );
  }
}

/// Charcoal pill call to action ("+ Add New" in the reference).
class BlackPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  const BlackPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusPill),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: p.charcoal,
            borderRadius: BorderRadius.circular(VetTokens.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: p.onCharcoal),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.onCharcoal,
                    fontSize: 14.5,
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

/// Italic two-line welcome ("Welcome back! / John" in the reference).
class ItalicWelcome extends StatelessWidget {
  final String greeting;
  final String name;
  const ItalicWelcome({super.key, required this.greeting, required this.name});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: context.palette.ink,
      fontSize: 30,
      fontWeight: FontWeight.w700,
      fontStyle: FontStyle.italic,
      height: 1.18,
      letterSpacing: -0.4,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
        if (name.isNotEmpty)
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
      ],
    );
  }
}

/// One real count inside [WellnessOverviewCard]. Values must come from
/// live data — never invent a metric to fill the card.
class WellnessStat {
  final IconData icon;
  final String value;
  final String label;
  const WellnessStat({
    required this.icon,
    required this.value,
    required this.label,
  });
}

/// Mint health/practice overview card: title, an honest headline derived
/// from real records, frosted stat chips and an optional progress bar
/// whose [progress] is a real ratio (e.g. vaccinated / total pets).
/// Pass `progress: null` when there is nothing to ratio yet.
class WellnessOverviewCard extends StatelessWidget {
  final String title;
  final String headline;
  final String detail;
  final List<WellnessStat> stats;
  final double? progress;
  final String? progressLabel;
  final VoidCallback? onTap;
  final Widget? trailing;
  const WellnessOverviewCard({
    super.key,
    required this.title,
    required this.headline,
    required this.detail,
    this.stats = const [],
    this.progress,
    this.progressLabel,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final card = Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: p.pastelMint,
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null)
                trailing!
              else
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_rounded, size: 17, color: p.ink),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            headline,
            style: TextStyle(
              color: p.ink,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: TextStyle(
              color: p.ink.withValues(alpha: 0.72),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              "Today's status",
              style: TextStyle(
                color: p.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _statChip(context, stats[i])),
                ],
              ],
            ),
          ],
          if (progress != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: p.surface.withValues(alpha: 0.65),
                valueColor: AlwaysStoppedAnimation(p.charcoal),
              ),
            ),
            if (progressLabel != null) ...[
              const SizedBox(height: 6),
              Text(
                progressLabel!,
                style: TextStyle(
                  color: p.ink.withValues(alpha: 0.72),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
        onTap: onTap,
        child: card,
      ),
    );
  }

  Widget _statChip(BuildContext context, WellnessStat stat) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(stat.icon, size: 16, color: p.ink),
          const SizedBox(height: 6),
          Text(
            stat.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.ink.withValues(alpha: 0.68),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastel two-column quick-action card with a charcoal circle arrow.
class PastelActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const PastelActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusCard),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 128),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(VetTokens.radiusCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 22, color: p.ink),
                  const Spacer(),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: p.charcoal,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_outward_rounded,
                      size: 15,
                      color: p.onCharcoal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.ink.withValues(alpha: 0.68),
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White pill segmented selector with a charcoal selected segment
/// (Day / Week / Month / Year in the reference statistics screen).
class SegmentedTimeSelector extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  const SegmentedTimeSelector({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final current = labels.isEmpty
        ? 0
        : selectedIndex.clamp(0, labels.length - 1);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(VetTokens.radiusPill),
        border: Border.all(color: p.border.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == current,
                label: labels[i],
                child: InkWell(
                  borderRadius: BorderRadius.circular(VetTokens.radiusPill),
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: i == current ? p.charcoal : Colors.transparent,
                      borderRadius: BorderRadius.circular(VetTokens.radiusPill),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: i == current
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: i == current ? p.onCharcoal : p.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pastel pill category row with a charcoal circle arrow
/// (Vaccinations / Vet Visits / … in the reference health screen).
class HealthCategoryRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color color;
  final VoidCallback onTap;
  const HealthCategoryRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        borderRadius: BorderRadius.circular(VetTokens.radiusPill),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(VetTokens.radiusPill),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: p.ink),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.ink.withValues(alpha: 0.66),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.charcoal,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 17,
                  color: p.onCharcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plain bold section title with an optional text action, matching the
/// reference ("Pet Health Overview Card", "Nearby Veterinary").
class PastelSectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const PastelSectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.palette.ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: context.palette.ink,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    actionLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
      ],
    );
  }
}
