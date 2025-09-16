import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/game_theme.dart';

class LevelProgressBar extends StatefulWidget {
  final int level;
  final int currentExp;
  final int requiredExp;
  final double height;
  final bool showNumbers;
  final bool animated;
  
  const LevelProgressBar({
    Key? key,
    required this.level,
    required this.currentExp,
    required this.requiredExp,
    this.height = 32,
    this.showNumbers = true,
    this.animated = true,
  }) : super(key: key);
  
  @override
  State<LevelProgressBar> createState() => _LevelProgressBarState();
}

class _LevelProgressBarState extends State<LevelProgressBar> 
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _progressAnimation;
  double _previousProgress = 0;
  
  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    final progress = widget.currentExp / widget.requiredExp;
    _progressAnimation = Tween<double>(
      begin: _previousProgress,
      end: progress.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  void didUpdateWidget(LevelProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentExp != widget.currentExp || 
        oldWidget.requiredExp != widget.requiredExp) {
      _previousProgress = oldWidget.currentExp / oldWidget.requiredExp;
      final newProgress = widget.currentExp / widget.requiredExp;
      _progressAnimation = Tween<double>(
        begin: _previousProgress,
        end: newProgress.clamp(0.0, 1.0),
      ).animate(CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ));
    }
  }
  
  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final progress = widget.currentExp / widget.requiredExp;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // レベル表示
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLevelBadge(),
            if (widget.showNumbers)
              Text(
                '${widget.currentExp} / ${widget.requiredExp} EXP',
                style: TextStyle(
                  color: GameTheme.neonBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ).animate()
                .fadeIn(duration: 500.ms)
                .slideX(begin: 0.1, end: 0),
          ],
        ),
        const SizedBox(height: 8),
        
        // プログレスバー
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(widget.height / 2),
            border: Border.all(
              color: GameTheme.neonBlue.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // 背景グリッド
              ClipRRect(
                borderRadius: BorderRadius.circular(widget.height / 2),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _GridPainter(),
                ),
              ),
              
              // 進捗バー
              AnimatedBuilder(
                animation: widget.animated ? _progressAnimation : AlwaysStoppedAnimation(progress),
                builder: (context, child) {
                  final animatedProgress = widget.animated 
                    ? _progressAnimation.value 
                    : progress;
                  
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: animatedProgress,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: _getProgressGradient(),
                        borderRadius: BorderRadius.circular(widget.height / 2),
                        boxShadow: [
                          BoxShadow(
                            color: _getProgressColor().withOpacity(0.5),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // シマー効果
                          if (widget.animated)
                            Positioned.fill(
                              child: AnimatedBuilder(
                                animation: _glowController,
                                builder: (context, child) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(widget.height / 2),
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withOpacity(0.2),
                                          Colors.transparent,
                                        ],
                                        stops: [
                                          (_glowController.value - 0.3).clamp(0.0, 1.0),
                                          _glowController.value.clamp(0.0, 1.0),
                                          (_glowController.value + 0.3).clamp(0.0, 1.0),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          
                          // パーティクル効果
                          if (progress > 0.9)
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _ParticlePainter(
                                  animation: _glowController,
                                  color: GameTheme.primaryGold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              
              // パーセンテージ表示
              if (widget.showNumbers)
                Center(
                  child: Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.height * 0.4,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildLevelBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: GameTheme.goldGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: GameTheme.primaryGold.withOpacity(0.5),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.military_tech,
            color: GameTheme.shadowBlack,
            size: 20,
          ),
          const SizedBox(width: 4),
          Text(
            'LV ${widget.level}',
            style: TextStyle(
              color: GameTheme.shadowBlack,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    ).animate()
      .fadeIn(duration: 500.ms)
      .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
  }
  
  LinearGradient _getProgressGradient() {
    final progress = widget.currentExp / widget.requiredExp;
    
    if (progress > 0.9) {
      // もうすぐレベルアップ - ゴールドグラデーション
      return GameTheme.goldGradient;
    } else if (progress > 0.7) {
      // 高進捗 - ファイアグラデーション
      return GameTheme.fireGradient;
    } else if (progress > 0.4) {
      // 中進捗 - コズミックグラデーション
      return GameTheme.cosmicGradient;
    } else {
      // 低進捗 - アイスグラデーション
      return GameTheme.iceGradient;
    }
  }
  
  Color _getProgressColor() {
    final progress = widget.currentExp / widget.requiredExp;
    
    if (progress > 0.9) {
      return GameTheme.primaryGold;
    } else if (progress > 0.7) {
      return GameTheme.neonPink;
    } else if (progress > 0.4) {
      return GameTheme.cosmicPurple;
    } else {
      return GameTheme.neonBlue;
    }
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    
    const gridSize = 10.0;
    
    // 縦線
    for (double x = 0; x <= size.width; x += gridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }
    
    // 横線
    for (double y = 0; y <= size.height; y += gridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ParticlePainter extends CustomPainter {
  final Animation<double> animation;
  final Color color;
  final List<_Particle> particles = [];
  
  _ParticlePainter({
    required this.animation,
    required this.color,
  }) : super(repaint: animation) {
    // パーティクル生成
    for (int i = 0; i < 5; i++) {
      particles.add(_Particle());
    }
  }
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withOpacity(0.6);
    
    for (final particle in particles) {
      final progress = (animation.value + particle.offset) % 1.0;
      final x = size.width * progress;
      final y = size.height / 2 + math.sin(progress * math.pi * 2) * 5;
      final radius = 2.0 * (1.0 - progress);
      
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }
  
  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => false;
}

class _Particle {
  final double offset = math.Random().nextDouble();
}

import 'dart:math' as math;