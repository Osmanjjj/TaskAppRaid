import 'package:flutter/material.dart';
import 'dart:math' as math;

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
  late AnimationController _wingController;
  late AnimationController _fireController;
  late Animation<double> _breathingAnimation;
  late Animation<double> _wingAnimation;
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

    // 翼のアニメーション
    _wingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);

    _wingAnimation = Tween<double>(
      begin: -0.1,
      end: 0.1,
    ).animate(CurvedAnimation(
      parent: _wingController,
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
    _wingController.dispose();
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
          _wingAnimation,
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
                if (!widget.isDead) ...[
                  Positioned(
                    top: -30,
                    child: Transform.scale(
                      scale: _fireAnimation.value,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.orange.withOpacity(0.3),
                              Colors.red.withOpacity(0.2),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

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

                // 左翼
                Positioned(
                  left: -60,
                  top: 20,
                  child: Transform.rotate(
                    angle: -0.5 + _wingAnimation.value,
                    child: CustomPaint(
                      size: const Size(120, 100),
                      painter: DragonWingPainter(
                        color: widget.isDead ? Colors.grey[700]! : const Color(0xFF8B0000),
                      ),
                    ),
                  ),
                ),

                // 右翼
                Positioned(
                  right: -60,
                  top: 20,
                  child: Transform.rotate(
                    angle: 0.5 - _wingAnimation.value,
                    child: Transform.scale(
                      scaleX: -1,
                      child: CustomPaint(
                        size: const Size(120, 100),
                        painter: DragonWingPainter(
                          color: widget.isDead ? Colors.grey[700]! : const Color(0xFF8B0000),
                        ),
                      ),
                    ),
                  ),
                ),

                // ドラゴンの胴体
                Container(
                  width: 140,
                  height: 160,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(60),
                      topRight: Radius.circular(60),
                      bottomLeft: Radius.circular(40),
                      bottomRight: Radius.circular(40),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: widget.isDead
                          ? [
                              Colors.grey[600]!,
                              Colors.grey[800]!,
                            ]
                          : [
                              const Color(0xFFB22222),
                              const Color(0xFF8B0000),
                            ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.isDead
                            ? Colors.grey.withOpacity(0.5)
                            : Colors.red.withOpacity(0.6),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),

                // ドラゴンの首と頭
                Positioned(
                  top: -20,
                  child: Column(
                    children: [
                      // 頭
                      Container(
                        width: 80,
                        height: 70,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(30),
                            topRight: Radius.circular(30),
                            bottomLeft: Radius.circular(20),
                            bottomRight: Radius.circular(20),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: widget.isDead
                                ? [
                                    Colors.grey[500]!,
                                    Colors.grey[700]!,
                                  ]
                                : [
                                    const Color(0xFFDC143C),
                                    const Color(0xFFB22222),
                                  ],
                          ),
                        ),
                        child: Stack(
                          children: [
                            // 角
                            Positioned(
                              left: 10,
                              top: 5,
                              child: Transform.rotate(
                                angle: -0.3,
                                child: Container(
                                  width: 8,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: widget.isDead
                                        ? Colors.grey[400]
                                        : Colors.orange[900],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 10,
                              top: 5,
                              child: Transform.rotate(
                                angle: 0.3,
                                child: Container(
                                  width: 8,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: widget.isDead
                                        ? Colors.grey[400]
                                        : Colors.orange[900],
                                  ),
                                ),
                              ),
                            ),
                            // 目
                            Positioned(
                              left: 20,
                              top: 25,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.isDead
                                      ? Colors.grey
                                      : Colors.yellow[600],
                                  boxShadow: widget.isDead
                                      ? []
                                      : [
                                          BoxShadow(
                                            color: Colors.yellow.withOpacity(0.8),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                ),
                              ),
                            ),
                            Positioned(
                              right: 20,
                              top: 25,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: widget.isDead
                                      ? Colors.grey
                                      : Colors.yellow[600],
                                  boxShadow: widget.isDead
                                      ? []
                                      : [
                                          BoxShadow(
                                            color: Colors.yellow.withOpacity(0.8),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                ),
                              ),
                            ),
                            // 鼻の穴
                            Positioned(
                              bottom: 15,
                              left: 30,
                              child: Container(
                                width: 6,
                                height: 8,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(3),
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 15,
                              right: 30,
                              child: Container(
                                width: 6,
                                height: 8,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(3),
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 尻尾
                Positioned(
                  bottom: -10,
                  child: Transform.rotate(
                    angle: _wingAnimation.value * 0.5,
                    child: CustomPaint(
                      size: const Size(60, 80),
                      painter: DragonTailPainter(
                        color: widget.isDead ? Colors.grey[700]! : const Color(0xFF8B0000),
                      ),
                    ),
                  ),
                ),

                // 炎の息（生きているときのみ）
                if (!widget.isDead && _fireAnimation.value > 1.0) ...[
                  Positioned(
                    top: 30,
                    child: Transform.scale(
                      scale: _fireAnimation.value - 0.2,
                      child: Container(
                        width: 40,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.yellow.withOpacity(0.8),
                              Colors.orange.withOpacity(0.6),
                              Colors.red.withOpacity(0.3),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// 翼を描画するカスタムペインター
class DragonWingPainter extends CustomPainter {
  final Color color;

  DragonWingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.5)
      ..quadraticBezierTo(
        size.width * 0.2, size.height * 0.1,
        size.width * 0.5, size.height * 0.2,
      )
      ..quadraticBezierTo(
        size.width * 0.7, size.height * 0.1,
        size.width * 0.9, size.height * 0.3,
      )
      ..quadraticBezierTo(
        size.width * 0.8, size.height * 0.5,
        size.width * 0.85, size.height * 0.7,
      )
      ..quadraticBezierTo(
        size.width * 0.6, size.height * 0.6,
        size.width * 0.7, size.height * 0.9,
      )
      ..quadraticBezierTo(
        size.width * 0.4, size.height * 0.8,
        size.width * 0.1, size.height * 0.5,
      )
      ..close();

    canvas.drawPath(path, paint);

    // 翼の骨組み
    final bonePaint = Paint()
      ..color = color.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.5),
      Offset(size.width * 0.5, size.height * 0.2),
      bonePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.5),
      Offset(size.width * 0.7, size.height * 0.9),
      bonePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// 尻尾を描画するカスタムペインター
class DragonTailPainter extends CustomPainter {
  final Color color;

  DragonTailPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.5, 0)
      ..quadraticBezierTo(
        size.width * 0.3, size.height * 0.3,
        size.width * 0.4, size.height * 0.6,
      )
      ..quadraticBezierTo(
        size.width * 0.2, size.height * 0.8,
        size.width * 0.1, size.height,
      )
      ..lineTo(size.width * 0.3, size.height * 0.95)
      ..quadraticBezierTo(
        size.width * 0.5, size.height * 0.7,
        size.width * 0.6, size.height * 0.5,
      )
      ..quadraticBezierTo(
        size.width * 0.7, size.height * 0.3,
        size.width * 0.5, 0,
      )
      ..close();

    canvas.drawPath(path, paint);

    // 尻尾の先の三角形
    final trianglePath = Path()
      ..moveTo(size.width * 0.1, size.height)
      ..lineTo(0, size.height * 0.85)
      ..lineTo(size.width * 0.15, size.height * 0.85)
      ..close();

    canvas.drawPath(trianglePath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}