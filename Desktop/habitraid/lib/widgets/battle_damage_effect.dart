import 'package:flutter/material.dart';
import 'dart:math' as math;

class BattleDamageEffect extends StatefulWidget {
  final int damage;
  final DamageType type;
  final VoidCallback? onComplete;
  
  const BattleDamageEffect({
    Key? key,
    required this.damage,
    required this.type,
    this.onComplete,
  }) : super(key: key);

  @override
  State<BattleDamageEffect> createState() => _BattleDamageEffectState();
}

class _BattleDamageEffectState extends State<BattleDamageEffect>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _positionController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _positionAnimation;
  
  final List<DamageParticle> _particles = [];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _generateParticles();
    _startAnimation();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _positionController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.5,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    _positionAnimation = Tween<Offset>(
      begin: const Offset(0, 20),
      end: const Offset(0, -50),
    ).animate(CurvedAnimation(
      parent: _positionController,
      curve: Curves.easeOut,
    ));
  }

  void _generateParticles() {
    final random = math.Random();
    final particleCount = widget.type == DamageType.critical ? 15 : 8;
    
    for (int i = 0; i < particleCount; i++) {
      _particles.add(DamageParticle(
        angle: (i * 360 / particleCount) * math.pi / 180,
        speed: 100 + random.nextDouble() * 150,
        size: 4 + random.nextDouble() * 8,
        color: _getDamageColor(),
      ));
    }
  }

  Color _getDamageColor() {
    switch (widget.type) {
      case DamageType.normal:
        return Colors.yellow;
      case DamageType.critical:
        return Colors.red;
      case DamageType.blocked:
        return Colors.blue;
      case DamageType.miss:
        return Colors.grey;
    }
  }

  void _startAnimation() async {
    await Future.wait([
      _scaleController.forward(),
      _positionController.forward(),
      _fadeController.forward(),
    ]);
    widget.onComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _fadeAnimation,
        _scaleAnimation,
        _positionAnimation,
      ]),
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // パーティクルエフェクト
            ..._particles.map((particle) => 
              Transform.translate(
                offset: Offset(
                  math.cos(particle.angle) * particle.speed * _positionController.value,
                  math.sin(particle.angle) * particle.speed * _positionController.value,
                ),
                child: Container(
                  width: particle.size * (1 - _fadeController.value),
                  height: particle.size * (1 - _fadeController.value),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: particle.color.withOpacity(_fadeAnimation.value),
                    boxShadow: [
                      BoxShadow(
                        color: particle.color.withOpacity(_fadeAnimation.value * 0.5),
                        blurRadius: particle.size,
                        spreadRadius: particle.size / 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // ダメージ数値
            Transform.translate(
              offset: _positionAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: Stack(
                    children: [
                      // アウトライン
                      Text(
                        widget.type == DamageType.miss 
                            ? 'MISS' 
                            : '-${widget.damage}',
                        style: TextStyle(
                          fontSize: widget.type == DamageType.critical ? 48 : 36,
                          fontWeight: FontWeight.w900,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 6
                            ..color = Colors.black,
                        ),
                      ),
                      // メインテキスト
                      Text(
                        widget.type == DamageType.miss 
                            ? 'MISS' 
                            : '-${widget.damage}',
                        style: TextStyle(
                          fontSize: widget.type == DamageType.critical ? 48 : 36,
                          fontWeight: FontWeight.w900,
                          color: _getDamageColor(),
                          shadows: [
                            Shadow(
                              color: _getDamageColor().withOpacity(0.8),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      // クリティカル表示
                      if (widget.type == DamageType.critical)
                        Positioned(
                          top: -10,
                          right: -20,
                          child: Transform.rotate(
                            angle: 0.3,
                            child: Text(
                              'CRITICAL!',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                                shadows: [
                                  Shadow(
                                    color: Colors.orange.withOpacity(0.8),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _positionController.dispose();
    super.dispose();
  }
}

enum DamageType {
  normal,
  critical,
  blocked,
  miss,
}

class DamageParticle {
  final double angle;
  final double speed;
  final double size;
  final Color color;
  
  DamageParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
  });
}

// スラッシュエフェクト

class SlashEffectWidget extends StatefulWidget {
  final Color color;
  final VoidCallback? onComplete;
  
  const SlashEffectWidget({
    Key? key,
    this.color = Colors.white,
    this.onComplete,
  }) : super(key: key);

  @override
  State<SlashEffectWidget> createState() => _SlashEffectWidgetState();
}

class _SlashEffectWidgetState extends State<SlashEffectWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    
    _controller.forward().then((_) {
      widget.onComplete?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(200, 200),
          painter: SlashPainter(
            progress: _animation.value,
            color: widget.color,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class SlashPainter extends CustomPainter {
  final double progress;
  final Color color;
  
  SlashPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(1 - progress * 0.8)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final startPoint = Offset(
      size.width * 0.2,
      size.height * 0.8,
    );
    final endPoint = Offset(
      size.width * 0.8,
      size.height * 0.2,
    );

    final currentEnd = Offset(
      startPoint.dx + (endPoint.dx - startPoint.dx) * progress,
      startPoint.dy + (endPoint.dy - startPoint.dy) * progress,
    );

    path.moveTo(startPoint.dx, startPoint.dy);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.5,
      currentEnd.dx,
      currentEnd.dy,
    );

    // 光の尾
    final glowPaint = Paint()
      ..color = color.withOpacity(0.3 * (1 - progress))
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}