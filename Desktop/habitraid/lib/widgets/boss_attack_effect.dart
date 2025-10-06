import 'package:flutter/material.dart';
import 'dart:math' as math;

class BossAttackEffect extends StatefulWidget {
  final String attackType;
  final VoidCallback onAnimationComplete;
  
  const BossAttackEffect({
    super.key,
    required this.attackType,
    required this.onAnimationComplete,
  });

  @override
  State<BossAttackEffect> createState() => _BossAttackEffectState();
}

class _BossAttackEffectState extends State<BossAttackEffect>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _fireballController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<Offset> _fireballPosition;
  
  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _fireballController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 3.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));
    
    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    ));
    
    _fireballPosition = Tween<Offset>(
      begin: const Offset(0, -2),
      end: const Offset(0, 2),
    ).animate(CurvedAnimation(
      parent: _fireballController,
      curve: Curves.easeInQuad,
    ));
    
    _startAnimation();
  }
  
  void _startAnimation() async {
    if (widget.attackType == 'fireball') {
      await _fireballController.forward();
      widget.onAnimationComplete();
    } else {
      await _controller.forward();
      widget.onAnimationComplete();
    }
  }
  
  @override
  void dispose() {
    _controller.dispose();
    _fireballController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (widget.attackType == 'fireball') {
      return _buildFireballAttack();
    } else if (widget.attackType == 'slash') {
      return _buildSlashAttack();
    } else if (widget.attackType == 'roar') {
      return _buildRoarAttack();
    }
    return const SizedBox.shrink();
  }
  
  Widget _buildFireballAttack() {
    return AnimatedBuilder(
      animation: _fireballController,
      builder: (context, child) {
        return SlideTransition(
          position: _fireballPosition,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.yellow,
                  Colors.orange,
                  Colors.red.shade700,
                  Colors.transparent,
                ],
                stops: const [0.2, 0.4, 0.7, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withOpacity(0.8),
                  blurRadius: 30,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 内側の炎
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.yellow,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.yellow.withOpacity(0.8),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
                // 火の粉エフェクト
                ...List.generate(6, (index) {
                  final angle = (index * 60) * (math.pi / 180);
                  return Transform.translate(
                    offset: Offset(
                      math.cos(angle) * 30,
                      math.sin(angle) * 30,
                    ),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.orange,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildSlashAttack() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: CustomPaint(
              size: const Size(300, 300),
              painter: SlashPainter(
                progress: _controller.value,
              ),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildRoarAttack() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.red.withOpacity(_opacityAnimation.value),
                  width: 3,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: List.generate(3, (index) {
                  return Container(
                    width: 200 - (index * 50),
                    height: 200 - (index * 50),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.red.withOpacity(
                          _opacityAnimation.value * (1 - index * 0.3),
                        ),
                        width: 2,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SlashPainter extends CustomPainter {
  final double progress;
  
  SlashPainter({required this.progress});
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.purple.withOpacity(1 - progress)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    final path = Path();
    final startX = size.width * 0.1;
    final startY = size.height * 0.1;
    final endX = size.width * 0.9;
    final endY = size.height * 0.9;
    
    path.moveTo(
      startX + (endX - startX) * progress * 0.3,
      startY + (endY - startY) * progress * 0.3,
    );
    path.lineTo(
      startX + (endX - startX) * progress,
      startY + (endY - startY) * progress,
    );
    
    canvas.drawPath(path, paint);
    
    // 追加のスラッシュエフェクト
    final paint2 = Paint()
      ..color = Colors.purple[300]!.withOpacity(0.5 * (1 - progress))
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    canvas.drawPath(path, paint2);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}