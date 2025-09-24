import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math' as math;
import 'dart:async';
import '../theme/game_theme.dart';

// 習慣達成時の気持ちいい演出ウィジェット
class HabitCompletionAnimation extends StatefulWidget {
  final String habitName;
  final int expGained;
  final int streakCount;
  final VoidCallback onAnimationComplete;
  final bool isPerfectTiming;
  final int comboCount;
  
  const HabitCompletionAnimation({
    super.key,
    required this.habitName,
    required this.expGained,
    this.streakCount = 0,
    required this.onAnimationComplete,
    this.isPerfectTiming = false,
    this.comboCount = 0,
  });

  @override
  State<HabitCompletionAnimation> createState() => _HabitCompletionAnimationState();
}

class _HabitCompletionAnimationState extends State<HabitCompletionAnimation>
    with TickerProviderStateMixin {
  // Confettiコントローラー
  late ConfettiController _confettiController;
  
  // アニメーションコントローラー
  late AnimationController _checkmarkController;
  late AnimationController _textController;
  late AnimationController _particleController;
  late AnimationController _comboController;
  late AnimationController _shineController;
  
  // アニメーション
  late Animation<double> _checkmarkScale;
  late Animation<double> _checkmarkRotation;
  late Animation<double> _textSlide;
  late Animation<double> _textOpacity;
  late Animation<double> _particleSpread;
  late Animation<double> _comboScale;
  late Animation<double> _shineSweep;
  
  // サウンド
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  // パーティクル
  final List<_Particle> _particles = [];
  final List<_StarBurst> _starBursts = [];
  Timer? _particleTimer;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _playCompletionSequence();
  }
  
  void _initializeAnimations() {
    // Confetti設定
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    
    // チェックマークアニメーション
    _checkmarkController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _checkmarkScale = Tween<double>(
      begin: 0.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _checkmarkController,
      curve: Curves.elasticOut,
    ));
    _checkmarkRotation = Tween<double>(
      begin: -0.5,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _checkmarkController,
      curve: Curves.bounceOut,
    ));
    
    // テキストアニメーション
    _textController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _textSlide = Tween<double>(
      begin: 50,
      end: 0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOutBack,
    ));
    _textOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeIn,
    ));
    
    // パーティクルアニメーション
    _particleController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _particleSpread = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.easeOut,
    ));
    
    // コンボアニメーション
    _comboController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _comboScale = Tween<double>(
      begin: 1.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _comboController,
      curve: Curves.elasticOut,
    ));
    
    // シャインエフェクト
    _shineController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();
    _shineSweep = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(
      parent: _shineController,
      curve: Curves.linear,
    ));
  }
  
  void _playCompletionSequence() async {
    // サウンド再生
    _playCompletionSound();
    
    // パーティクル生成
    _generateParticles();
    
    // アニメーション開始
    _checkmarkController.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    
    _textController.forward();
    _particleController.forward();
    
    if (widget.comboCount > 0) {
      _comboController.forward();
    }
    
    // 紙吹雪
    _confettiController.play();
    
    // Perfect Timing特別演出
    if (widget.isPerfectTiming) {
      _playPerfectTimingEffect();
    }
    
    // 連続達成特別演出
    if (widget.streakCount >= 7) {
      _playStreakBonusEffect();
    }
    
    // 完了コールバック
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        widget.onAnimationComplete();
      }
    });
  }
  
  void _playCompletionSound() async {
    try {
      // 基本完了音
      await _audioPlayer.play(AssetSource('sounds/task_complete.mp3'));
      
      // コンボ音
      if (widget.comboCount > 1) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _audioPlayer.play(AssetSource('sounds/combo_${math.min(widget.comboCount, 5)}.mp3'));
        });
      }
      
      // パーフェクトタイミング音
      if (widget.isPerfectTiming) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _audioPlayer.play(AssetSource('sounds/perfect_timing.mp3'));
        });
      }
    } catch (e) {
      print('Sound error: $e');
    }
  }
  
  void _generateParticles() {
    const particleCount = 20;
    final center = const Offset(200, 300);
    
    for (int i = 0; i < particleCount; i++) {
      final angle = (math.pi * 2 * i) / particleCount;
      final velocity = Offset(
        math.cos(angle) * 3,
        math.sin(angle) * 3,
      );
      
      _particles.add(_Particle(
        position: center,
        velocity: velocity,
        color: _getParticleColor(i),
        size: 8 + math.Random().nextDouble() * 4,
      ));
    }
    
    // パーティクル更新タイマー
    _particleTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        for (var particle in _particles) {
          particle.update();
        }
        _particles.removeWhere((p) => p.lifetime > 120);
        
        for (var star in _starBursts) {
          star.update();
        }
        _starBursts.removeWhere((s) => s.lifetime > 60);
      });
    });
  }
  
  Color _getParticleColor(int index) {
    final colors = [
      GameTheme.primaryGold,
      Colors.yellow,
      Colors.orange,
      Colors.green,
      Colors.blue,
      Colors.purple,
    ];
    return colors[index % colors.length];
  }
  
  void _playPerfectTimingEffect() {
    // 星のバースト効果
    setState(() {
      for (int i = 0; i < 8; i++) {
        _starBursts.add(_StarBurst(
          position: const Offset(200, 300),
          delay: i * 100,
        ));
      }
    });
  }
  
  void _playStreakBonusEffect() {
    // 虹色のウェーブ効果
    setState(() {
      // 追加の紙吹雪
      _confettiController.play();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 背景シャインエフェクト
          AnimatedBuilder(
            animation: _shineSweep,
            builder: (context, child) {
              return CustomPaint(
                size: Size.infinite,
                painter: _ShinePainter(
                  sweepPosition: _shineSweep.value,
                  isPerfect: widget.isPerfectTiming,
                ),
              );
            },
          ),
          
          // パーティクル
          ..._particles.map((particle) => Positioned(
            left: particle.position.dx,
            top: particle.position.dy,
            child: Container(
              width: particle.size * (1 - particle.lifetime / 120),
              height: particle.size * (1 - particle.lifetime / 120),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: particle.color.withOpacity(1 - particle.lifetime / 120),
                boxShadow: [
                  BoxShadow(
                    color: particle.color.withOpacity(0.5),
                    blurRadius: particle.size,
                    spreadRadius: particle.size / 2,
                  ),
                ],
              ),
            ),
          )),
          
          // スターバースト
          ..._starBursts.map((star) => _buildStarBurst(star)),
          
          // 紙吹雪
          ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              Colors.green,
              Colors.blue,
              Colors.pink,
              Colors.orange,
              Colors.purple,
            ],
            createParticlePath: _drawStar,
            numberOfParticles: 30,
            gravity: 0.1,
            emissionFrequency: 0.01,
            minimumSize: const Size(10, 10),
            maximumSize: const Size(30, 30),
          ),
          
          // メインコンテンツ
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // チェックマーク
              AnimatedBuilder(
                animation: _checkmarkController,
                builder: (context, child) {
                  return Transform(
                    transform: Matrix4.identity()
                      ..scale(_checkmarkScale.value)
                      ..rotateZ(_checkmarkRotation.value),
                    alignment: Alignment.center,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.green.shade400,
                            Colors.green.shade600,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.5),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 80,
                      ),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 30),
              
              // 習慣名と経験値
              AnimatedBuilder(
                animation: _textController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _textSlide.value),
                    child: Opacity(
                      opacity: _textOpacity.value,
                      child: Column(
                        children: [
                          Text(
                            '完了！',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.5),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.habitName,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  GameTheme.primaryGold.withOpacity(0.8),
                                  Colors.yellow.withOpacity(0.8),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '+${widget.expGained} EXP',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              
              // コンボ表示
              if (widget.comboCount > 1)
                AnimatedBuilder(
                  animation: _comboController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _comboScale.value,
                      child: Container(
                        margin: const EdgeInsets.only(top: 20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.orange, Colors.red],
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
                          '${widget.comboCount}コンボ！',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              
              // パーフェクトタイミング
              if (widget.isPerfectTiming)
                Container(
                  margin: const EdgeInsets.only(top: 20),
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.yellow, Colors.orange, Colors.yellow],
                    ).createShader(bounds),
                    child: const Text(
                      'PERFECT TIMING!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              
              // ストリーク表示
              if (widget.streakCount >= 3)
                Container(
                  margin: const EdgeInsets.only(top: 15),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${widget.streakCount}日連続達成！',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildStarBurst(_StarBurst star) {
    if (star.lifetime < star.delay ~/ 16) {
      return const SizedBox();
    }
    
    final progress = (star.lifetime - star.delay ~/ 16) / 60;
    final scale = 1.0 + progress * 2;
    final opacity = 1.0 - progress;
    
    return Positioned(
      left: star.position.dx - 50 * scale,
      top: star.position.dy - 50 * scale,
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity,
          child: Icon(
            Icons.star,
            color: Colors.yellow,
            size: 100,
          ),
        ),
      ),
    );
  }
  
  Path _drawStar(Size size) {
    final path = Path();
    final double halfWidth = size.width / 2;
    final double halfHeight = size.height / 2;
    
    path.moveTo(halfWidth, 0);
    
    for (int i = 0; i < 5; i++) {
      final double outerX = halfWidth + halfWidth * math.cos((i * 72 - 90) * math.pi / 180);
      final double outerY = halfHeight + halfHeight * math.sin((i * 72 - 90) * math.pi / 180);
      
      final double innerX = halfWidth + (halfWidth * 0.5) * math.cos(((i * 72) + 36 - 90) * math.pi / 180);
      final double innerY = halfHeight + (halfHeight * 0.5) * math.sin(((i * 72) + 36 - 90) * math.pi / 180);
      
      if (i == 0) {
        path.moveTo(outerX, outerY);
      } else {
        path.lineTo(outerX, outerY);
      }
      path.lineTo(innerX, innerY);
    }
    
    path.close();
    return path;
  }
  
  @override
  void dispose() {
    _confettiController.dispose();
    _checkmarkController.dispose();
    _textController.dispose();
    _particleController.dispose();
    _comboController.dispose();
    _shineController.dispose();
    _audioPlayer.dispose();
    _particleTimer?.cancel();
    super.dispose();
  }
}

// パーティクルクラス
class _Particle {
  Offset position;
  final Offset velocity;
  final Color color;
  final double size;
  int lifetime = 0;
  
  _Particle({
    required this.position,
    required this.velocity,
    required this.color,
    required this.size,
  });
  
  void update() {
    position = Offset(
      position.dx + velocity.dx,
      position.dy + velocity.dy,
    );
    lifetime++;
  }
}

// スターバーストクラス
class _StarBurst {
  final Offset position;
  final int delay;
  int lifetime = 0;
  
  _StarBurst({
    required this.position,
    required this.delay,
  });
  
  void update() {
    lifetime++;
  }
}

// シャインペインター
class _ShinePainter extends CustomPainter {
  final double sweepPosition;
  final bool isPerfect;
  
  _ShinePainter({
    required this.sweepPosition,
    required this.isPerfect,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    if (!isPerfect) return;
    
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          Colors.white.withOpacity(0.3),
          Colors.transparent,
        ],
        stops: [
          math.max(0, sweepPosition - 0.3),
          sweepPosition,
          math.min(1, sweepPosition + 0.3),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      paint,
    );
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}