
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../services/pet_repository.dart';

// =====================================================
// PET CARD
// Light premium design + entrance and heart animations.
// =====================================================

class PetCard extends StatefulWidget {
  final String name;
  final String breed;
  final int age;
  final String imagePath;
  final Uint8List? imageBytes;
  final bool isVaccinated;
  final String? petId;
  final bool isFavorite;

  final VoidCallback? onTap;
  final Duration animationDelay;

  const PetCard({
    super.key,
    required this.name,
    required this.breed,
    required this.age,
    required this.imagePath,
    this.imageBytes,
    required this.isVaccinated,
    this.petId,
    this.isFavorite = false,
    this.onTap,
    this.animationDelay = Duration.zero,
  });

  @override
  State<PetCard> createState() => _PetCardState();
}

class _PetCardState extends State<PetCard>
    with SingleTickerProviderStateMixin {

  // LIGHT COLOUR PALETTE
  static const Color darkText = Color(0xFF243447);
  static const Color greyText = Color(0xFF65758B);
  static const Color teal = Color(0xFF16B8A6);
  static const Color white = Color(0xFFFFFFFF);

  // Entrance animation controller.
  late final AnimationController _controller;

  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;

  // Local favourite state.
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    // Stagger card animations.
    if (widget.animationDelay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.animationDelay, () {
        if (mounted) {
          _controller.forward();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant PetCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) _isFavorite = widget.isFavorite;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ENTRANCE ANIMATION
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: _buildCard(),
        ),
      ),
    );
  }

  Widget _buildCard() {
    // White rounded material card.
    return Material(
      color: white,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.055),
      borderRadius: BorderRadius.circular(23),
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(23),
        splashColor: teal.withValues(alpha: 0.09),
        highlightColor: teal.withValues(alpha: 0.035),

        child: Container(
          padding: const EdgeInsets.all(12),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: const Color(0xFFD9E1E8),
              width: 1,
            ),
          ),

          child: Row(
            children: [
              // =====================================
              // PET IMAGE
              // =====================================

              Hero(
                tag: 'pet-${widget.name}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: widget.imageBytes != null
                      ? Image.memory(
                          widget.imageBytes!,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _imageFallback(),
                        )
                      : Image.asset(
                          widget.imagePath,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _imageFallback(),
                        ),
                ),
              ),

              const SizedBox(width: 13),

              // =====================================
              // PET DETAILS
              // =====================================

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // NAME
                    Text(
                      widget.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: darkText,
                        letterSpacing: -0.3,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // BREED AND AGE
                    Text(
                      '${widget.breed}  •  ${widget.age} '
                      '${widget.age == 1 ? 'year' : 'years'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: greyText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 9),

                    // VACCINATION BADGE
                    _vaccinationBadge(),
                  ],
                ),
              ),

              const SizedBox(width: 5),

              // =====================================
              // ANIMATED FAVOURITE BUTTON
              // =====================================

              IconButton(
                tooltip: _isFavorite
                    ? 'Remove from favourites'
                    : 'Add to favourites',

                onPressed: () {
                  final next = !_isFavorite;
                  setState(() => _isFavorite = next);
                  final id = widget.petId;
                  if (id != null) {
                    PetRepository.instance.setFavorite(id, next).catchError((_) {
                      if (mounted) setState(() => _isFavorite = !next);
                    });
                  }
                },

                constraints: const BoxConstraints(
                  minWidth: 42,
                  minHeight: 42,
                ),

                padding: EdgeInsets.zero,

                icon: AnimatedScale(
                  scale: _isFavorite ? 1.2 : 1.0,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.elasticOut,

                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(
                        scale: animation,
                        child: FadeTransition(
                          opacity: animation,
                          child: child,
                        ),
                      );
                    },

                    child: Icon(
                      _isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,

                      key: ValueKey(_isFavorite),

                      color: _isFavorite
                          ? const Color(0xFFE97886)
                          : const Color(0xFF65758B),

                      size: 23,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _imageFallback() {
    return Container(
      width: 76,
      height: 76,
      color: const Color(0xFFE4F6F3),
      child: const Icon(
        Icons.pets_rounded,
        color: teal,
        size: 32,
      ),
    );
  }

  // =====================================
  // VACCINATION STATUS
  // =====================================

  Widget _vaccinationBadge() {
    final Color statusColor = widget.isVaccinated
        ? teal
        : const Color(0xFFA87534);

    final Color backgroundColor = widget.isVaccinated
        ? const Color(0xFFE4F6F3)
        : const Color(0xFFEAF0F5);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),

      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            widget.isVaccinated
                ? Icons.verified_rounded
                : Icons.warning_amber_rounded,
            size: 14,
            color: statusColor,
          ),

          const SizedBox(width: 5),

          Text(
            widget.isVaccinated
                ? 'Vaccinated'
                : 'Not vaccinated',

            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}
