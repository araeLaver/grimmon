import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/grim_character.dart';

/// Displays a [GrimCharacter] with lively breathing/floating animation,
/// elemental aura, style frame, and playful bounce on tap.
class AnimatedCharacterWidget extends StatefulWidget {
  final GrimCharacter character;
  final double size;
  final bool interactive;
  final VoidCallback? onTapReaction;
  final bool hitShake;

  const AnimatedCharacterWidget({
    super.key,
    required this.character,
    this.size = 180,
    this.interactive = true,
    this.onTapReaction,
    this.hitShake = false,
  });

  @override
  State<AnimatedCharacterWidget> createState() =>
      _AnimatedCharacterWidgetState();
}

class _AnimatedCharacterWidgetState extends State<AnimatedCharacterWidget>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _bounceController;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedCharacterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hitShake && !oldWidget.hitShake) {
      _bounceController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.interactive) return;
    _bounceController.forward(from: 0);
    widget.onTapReaction?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final hasTransformed = c.transformedImagePath != null &&
        c.transformedImagePath!.isNotEmpty &&
        File(c.transformedImagePath!).existsSync();
    final hasOriginal = c.imagePath != null &&
        c.imagePath!.isNotEmpty &&
        File(c.imagePath!).existsSync();
    final displayPath = hasTransformed
        ? c.transformedImagePath!
        : (hasOriginal ? c.imagePath! : null);

    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idleController, _bounceController]),
        builder: (context, child) {
          final floatY = sin(_idleController.value * pi) * 7;
          final breatheScale = 1.0 + sin(_idleController.value * pi) * 0.03;

          final bounceT = _bounceController.value;
          final jumpY = widget.hitShake
              ? 0.0
              : -sin(bounceT * pi) * 26;
          final shakeX = widget.hitShake
              ? sin(bounceT * pi * 6) * 10
              : 0.0;
          final spin = widget.hitShake
              ? 0.0
              : sin(bounceT * pi) * 0.14;

          return Transform.translate(
            offset: Offset(shakeX, -floatY + jumpY),
            child: Transform.rotate(
              angle: spin,
              child: Transform.scale(
                scale: breatheScale,
                child: child,
              ),
            ),
          );
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Elemental glowing aura
              Container(
                width: widget.size * 0.96,
                height: widget.size * 0.96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      c.element.color.withValues(alpha: 0.36),
                      c.accentColor.withValues(alpha: 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              // Stylized character medallion/card body
              Container(
                width: widget.size * 0.82,
                height: widget.size * 0.82,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    c.style == ArtStyle.pixel ? 14 : widget.size * 0.24,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      c.primaryColor.withValues(alpha: 0.16),
                    ],
                  ),
                  border: Border.all(
                    color: c.rarity.color,
                    width: c.rarity.index >= Rarity.ssr.index ? 4 : 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: c.element.color.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (displayPath != null)
                      Padding(
                        padding: EdgeInsets.all(hasTransformed ? 0 : 8),
                        child: Image.file(
                          File(displayPath),
                          fit: hasTransformed ? BoxFit.cover : BoxFit.contain,
                        ),
                      )
                    else
                      _ProceduralMonsterAvatar(character: c),
                    // Subtle glossy highlight for 3D toy feel
                    if (c.style == ArtStyle.toy3d)
                      Positioned(
                        top: -20,
                        left: -20,
                        child: Container(
                          width: widget.size * 0.55,
                          height: widget.size * 0.35,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Element badge at bottom-right
              Positioned(
                right: widget.size * 0.05,
                bottom: widget.size * 0.05,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: c.element.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Text(
                    c.element.emoji,
                    style: TextStyle(fontSize: widget.size * 0.11),
                  ),
                ),
              ),
              // Style pill at top-left
              Positioned(
                left: widget.size * 0.04,
                top: widget.size * 0.04,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: c.rarity.gradient),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    c.rarity.badge,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: max(9, widget.size * 0.065),
                    ),
                  ),
                ),
              ),
              // Evolution crown/star emblem at top-right (Stage 2+)
              if (c.evolutionStage >= 2)
                Positioned(
                  right: widget.size * 0.04,
                  top: widget.size * 0.02,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.evolutionStage >= 3
                          ? const Color(0xFFFFC933)
                          : const Color(0xFF5B4BFF),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      c.evolutionStage >= 3 ? '👑' : '⭐',
                      style: TextStyle(fontSize: max(11, widget.size * 0.095)),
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

class _ProceduralMonsterAvatar extends StatelessWidget {
  final GrimCharacter character;
  const _ProceduralMonsterAvatar({required this.character});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            character.primaryColor.withValues(alpha: 0.25),
            character.accentColor.withValues(alpha: 0.35),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              character.style.emoji,
              style: const TextStyle(fontSize: 42),
            ),
            const SizedBox(height: 4),
            Text(
              character.element.emoji,
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
      ),
    );
  }
}
