import 'package:flutter/material.dart';
import 'dart:math' as math;

class LevelUpAnimation extends StatefulWidget {
  final int newLevel;
  final VoidCallback onComplete;

  const LevelUpAnimation({
    super.key,
    required this.newLevel,
    required this.onComplete,
  });

  @override
  State<LevelUpAnimation> createState() => _LevelUpAnimationState();
}

class _LevelUpAnimationState extends State<LevelUpAnimation>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _rotateController;
  late AnimationController _fadeController;
  late AnimationController _particleController;
  
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _particleAnimation;

  final List<ParticleInfo> _particles = [];
  final int _particleCount = 30;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startAnimation();
  }

  void _initAnimations() {
    // スケールアニメーション
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    // 回転アニメーション
    _rotateController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _rotateAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _rotateController,
      curve: Curves.linear,
    ));

    // フェードアニメーション
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    // パーティクルアニメーション
    _particleController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _particleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.easeOut,
    ));

    // パーティクル生成
    _generateParticles();
  }

  void _generateParticles() {
    final random = math.Random();
    for (int i = 0; i < _particleCount; i++) {
      _particles.add(ParticleInfo(
        angle: random.nextDouble() * 2 * math.pi,
        speed: 100 + random.nextDouble() * 200,
        size: 4 + random.nextDouble() * 8,
        color: [
          Colors.yellow,
          Colors.orange,
          Colors.amber,
          Colors.yellow[700]!,
        ][random.nextInt(4)],
      ));
    }
  }

  void _startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _scaleController.forward();
    _rotateController.repeat();
    _particleController.forward();
    
    await Future.delayed(const Duration(seconds: 2));
    await _fadeController.forward();
    
    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _rotateController.dispose();
    _fadeController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _scaleAnimation,
        _rotateAnimation,
        _fadeAnimation,
        _particleAnimation,
      ]),
      builder: (context, child) {
        return Container(
          color: Colors.black.withOpacity(0.8 * _fadeAnimation.value),
          child: Stack(
            children: [
              // パーティクル
              ..._particles.map((particle) {
                final distance = particle.speed * _particleAnimation.value;
                final x = math.cos(particle.angle) * distance;
                final y = math.sin(particle.angle) * distance;
                final opacity = ((1.0 - _particleAnimation.value) * _fadeAnimation.value).clamp(0.0, 1.0);
                
                return Positioned(
                  left: MediaQuery.of(context).size.width / 2 + x - particle.size / 2,
                  top: MediaQuery.of(context).size.height / 2 + y - particle.size / 2,
                  child: Container(
                    width: particle.size,
                    height: particle.size,
                    decoration: BoxDecoration(
                      color: particle.color.withOpacity(opacity),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: particle.color.withOpacity(opacity * 0.5),
                          blurRadius: particle.size,
                          spreadRadius: particle.size / 2,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
              
              // メインコンテンツ
              Center(
                child: Opacity(
                  opacity: _fadeAnimation.value,
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 光る背景円
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            // 外側の光
                            Transform.rotate(
                              angle: _rotateAnimation.value,
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.yellow.withOpacity(0.3),
                                      Colors.orange.withOpacity(0.2),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // 内側の光
                            Transform.rotate(
                              angle: -_rotateAnimation.value * 0.5,
                              child: Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.yellow.withOpacity(0.5),
                                      Colors.amber.withOpacity(0.3),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // レベルアップアイコン
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.amber,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 10,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.arrow_upward,
                                size: 60,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // レベルアップテキスト
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [
                              Colors.yellow,
                              Colors.orange,
                              Colors.yellow,
                            ],
                            stops: [
                              0.0,
                              0.5,
                              1.0,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            transform: GradientRotation(_rotateAnimation.value),
                          ).createShader(bounds),
                          child: const Text(
                            'LEVEL UP!',
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // 新しいレベル
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.orange, Colors.amber],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withOpacity(0.5),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Text(
                            'Lv.${widget.newLevel}',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // おめでとうメッセージ
                        Text(
                          'おめでとうございます！',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        
                        const SizedBox(height: 10),
                        
                        Text(
                          '新しい力を手に入れました',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ParticleInfo {
  final double angle;
  final double speed;
  final double size;
  final Color color;

  ParticleInfo({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
  });
}

// 使用例を表示する関数
void showLevelUpAnimation(BuildContext context, int newLevel) {
  showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    builder: (context) => LevelUpAnimation(
      newLevel: newLevel,
      onComplete: () {
        Navigator.of(context).pop();
      },
    ),
  );
}