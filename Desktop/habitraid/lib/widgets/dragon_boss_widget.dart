import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'rpg_pixel_characters.dart';

class DragonBossWidget extends StatefulWidget {
  final bool isDead;
  final double shakeOffset;
  final VoidCallback? onHit;

  const DragonBossWidget({
    super.key,
    this.isDead = false,
    this.shakeOffset = 0,
    this.onHit,
  });

  @override
  State<DragonBossWidget> createState() => _DragonBossWidgetState();
}

class _DragonBossWidgetState extends State<DragonBossWidget>
    with TickerProviderStateMixin {
  late AnimationController _breathingController;
  late AnimationController _fireController;
  late Animation<double> _breathingAnimation;
  late Animation<double> _fireAnimation;

  @override
  void initState() {
    super.initState();

    // 呼吸アニメーション
    _breathingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _breathingAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _breathingController,
      curve: Curves.easeInOut,
    ));

    // 炎のアニメーション
    _fireController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _fireAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _fireController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _breathingController.dispose();
    _fireController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(widget.shakeOffset, 0),
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _breathingAnimation,
          _fireAnimation,
        ]),
        builder: (context, child) {
          return Transform.scale(
            scale: _breathingAnimation.value,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // 背景の炎エフェクト
                if (!widget.isDead)
                  Positioned(
                    top: -30,
                    child: Transform.scale(
                      scale: _fireAnimation.value,
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.purple.withOpacity(0.3),
                              Colors.deepPurple.withOpacity(0.2),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                
                // ドラゴンの影
                Positioned(
                  bottom: -20,
                  child: Container(
                    width: 180,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(90),
                      gradient: RadialGradient(
                        colors: [
                          Colors.black.withOpacity(0.4),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                
                // 新しいRPGピクセルアートのドラゴンボス
                ColorFiltered(
                  colorFilter: widget.isDead
                      ? const ColorFilter.mode(
                          Colors.grey,
                          BlendMode.saturation,
                        )
                      : const ColorFilter.mode(
                          Colors.transparent,
                          BlendMode.multiply,
                        ),
                  child: RPGPixelCharacter(
                    characterId: 'dragon_boss',
                    size: 200,
                    animate: !widget.isDead,
                  ),
                ),
                
                // 攻撃時のエフェクト
                if (!widget.isDead)
                  Positioned(
                    bottom: 50,
                    child: AnimatedBuilder(
                      animation: _fireAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _fireAnimation.value * 0.5,
                          child: Container(
                            width: 100,
                            height: 30,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(50),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.purple.withOpacity(0.6),
                                  Colors.deepPurple.withOpacity(0.3),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}