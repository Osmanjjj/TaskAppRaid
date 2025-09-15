import 'package:flutter/material.dart';
import 'dart:math' as math;

class BossSpriteWidget extends StatefulWidget {
  final String bossName;
  final double size;
  final bool isAttacking;
  final bool isDamaged;
  
  const BossSpriteWidget({
    super.key,
    required this.bossName,
    this.size = 200,
    this.isAttacking = false,
    this.isDamaged = false,
  });
  
  @override
  State<BossSpriteWidget> createState() => _BossSpriteWidgetState();
}

class _BossSpriteWidgetState extends State<BossSpriteWidget>
    with TickerProviderStateMixin {
  late AnimationController _breathingController;
  late AnimationController _floatingController;
  late Animation<double> _breathingAnimation;
  late Animation<double> _floatingAnimation;
  
  @override
  void initState() {
    super.initState();
    
    _breathingController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _floatingController = AnimationController(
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
    
    _floatingAnimation = Tween<double>(
      begin: -5,
      end: 5,
    ).animate(CurvedAnimation(
      parent: _floatingController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  void dispose() {
    _breathingController.dispose();
    _floatingController.dispose();
    super.dispose();
  }
  
  Widget _buildSlimeKing() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Shadow
        Transform.translate(
          offset: const Offset(0, 80),
          child: Container(
            width: widget.size * 0.8,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(50),
            ),
          ),
        ),
        // Main body
        AnimatedBuilder(
          animation: Listenable.merge([_breathingAnimation, _floatingAnimation]),
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _floatingAnimation.value),
              child: Transform.scale(
                scale: _breathingAnimation.value,
                child: Container(
                  width: widget.size,
                  height: widget.size * 0.9,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: widget.isDamaged
                          ? [Colors.red.shade300, Colors.red.shade600]
                          : [Colors.purple.shade300, Colors.purple.shade600],
                      center: const Alignment(-0.3, -0.5),
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(widget.size * 0.4),
                      topRight: Radius.circular(widget.size * 0.4),
                      bottomLeft: Radius.circular(widget.size * 0.2),
                      bottomRight: Radius.circular(widget.size * 0.2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Crown
                      Positioned(
                        top: 5,
                        left: widget.size * 0.3,
                        child: Transform.rotate(
                          angle: -0.2,
                          child: const Text(
                            '👑',
                            style: TextStyle(fontSize: 40),
                          ),
                        ),
                      ),
                      // Eyes
                      Positioned(
                        top: widget.size * 0.3,
                        left: widget.size * 0.25,
                        child: _buildEye(widget.isAttacking),
                      ),
                      Positioned(
                        top: widget.size * 0.3,
                        right: widget.size * 0.25,
                        child: _buildEye(widget.isAttacking),
                      ),
                      // Mouth
                      Positioned(
                        bottom: widget.size * 0.25,
                        left: widget.size * 0.35,
                        right: widget.size * 0.35,
                        child: Container(
                          height: widget.isAttacking ? 15 : 8,
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildDragon() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Shadow
        Transform.translate(
          offset: const Offset(0, 90),
          child: Container(
            width: widget.size * 0.9,
            height: 25,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(50),
            ),
          ),
        ),
        // Dragon body
        AnimatedBuilder(
          animation: Listenable.merge([_breathingAnimation, _floatingAnimation]),
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _floatingAnimation.value),
              child: Transform.scale(
                scale: _breathingAnimation.value,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Wings
                    ...List.generate(2, (index) {
                      final isLeft = index == 0;
                      return Transform.rotate(
                        angle: (isLeft ? -1 : 1) * 
                            (0.3 + math.sin(_breathingController.value * math.pi) * 0.1),
                        child: Transform.translate(
                          offset: Offset(isLeft ? -widget.size * 0.4 : widget.size * 0.4, -20),
                          child: CustomPaint(
                            size: Size(widget.size * 0.5, widget.size * 0.6),
                            painter: WingPainter(
                              color: widget.isDamaged ? Colors.red : Colors.red.shade800,
                              isLeft: isLeft,
                            ),
                          ),
                        ),
                      );
                    }),
                    // Body
                    Container(
                      width: widget.size * 0.7,
                      height: widget.size * 0.9,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: widget.isDamaged
                              ? [Colors.orange, Colors.red.shade900]
                              : [Colors.red.shade600, Colors.red.shade900],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(widget.size * 0.3),
                          topRight: Radius.circular(widget.size * 0.3),
                          bottomLeft: Radius.circular(widget.size * 0.15),
                          bottomRight: Radius.circular(widget.size * 0.15),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.5),
                            blurRadius: 25,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Horns
                          Positioned(
                            top: 10,
                            left: 20,
                            child: Transform.rotate(
                              angle: -0.5,
                              child: Container(
                                width: 15,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.yellow.shade100,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 20,
                            child: Transform.rotate(
                              angle: 0.5,
                              child: Container(
                                width: 15,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.yellow.shade100,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                          // Eyes
                          Positioned(
                            top: widget.size * 0.25,
                            left: widget.size * 0.15,
                            child: _buildDragonEye(widget.isAttacking),
                          ),
                          Positioned(
                            top: widget.size * 0.25,
                            right: widget.size * 0.15,
                            child: _buildDragonEye(widget.isAttacking),
                          ),
                          // Nostrils with fire
                          if (widget.isAttacking) ...[
                            Positioned(
                              bottom: widget.size * 0.35,
                              left: widget.size * 0.25,
                              child: Container(
                                width: 20,
                                height: 30,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.orange,
                                      Colors.red,
                                      Colors.transparent,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: widget.size * 0.35,
                              right: widget.size * 0.25,
                              child: Container(
                                width: 20,
                                height: 30,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.orange,
                                      Colors.red,
                                      Colors.transparent,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildEye(bool isAngry) {
    return Container(
      width: 20,
      height: isAngry ? 8 : 20,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: isAngry ? Colors.red : Colors.black,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
  
  Widget _buildDragonEye(bool isAngry) {
    return Container(
      width: 25,
      height: isAngry ? 10 : 25,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: isAngry
              ? [Colors.yellow, Colors.orange, Colors.red]
              : [Colors.yellow, Colors.amber],
        ),
        borderRadius: BorderRadius.circular(isAngry ? 20 : 12),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.5),
            blurRadius: 5,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 8,
          height: isAngry ? 6 : 15,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    if (widget.bossName.contains('スライム')) {
      return _buildSlimeKing();
    } else if (widget.bossName.contains('ドラゴン')) {
      return _buildDragon();
    } else {
      // Default boss
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: Colors.grey,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.help_outline,
          size: 80,
          color: Colors.white,
        ),
      );
    }
  }
}

class WingPainter extends CustomPainter {
  final Color color;
  final bool isLeft;
  
  WingPainter({required this.color, required this.isLeft});
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    final path = Path();
    
    if (isLeft) {
      path.moveTo(size.width, size.height * 0.5);
      path.quadraticBezierTo(
        size.width * 0.3, size.height * 0.2,
        0, 0,
      );
      path.quadraticBezierTo(
        size.width * 0.2, size.height * 0.5,
        size.width * 0.1, size.height,
      );
      path.quadraticBezierTo(
        size.width * 0.6, size.height * 0.8,
        size.width, size.height * 0.5,
      );
    } else {
      path.moveTo(0, size.height * 0.5);
      path.quadraticBezierTo(
        size.width * 0.7, size.height * 0.2,
        size.width, 0,
      );
      path.quadraticBezierTo(
        size.width * 0.8, size.height * 0.5,
        size.width * 0.9, size.height,
      );
      path.quadraticBezierTo(
        size.width * 0.4, size.height * 0.8,
        0, size.height * 0.5,
      );
    }
    
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}