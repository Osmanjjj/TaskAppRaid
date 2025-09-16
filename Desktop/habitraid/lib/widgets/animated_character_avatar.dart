import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/game_theme.dart';
import 'dart:math' as math;

class AnimatedCharacterAvatar extends StatefulWidget {
  final int level;
  final String? imageUrl;
  final double size;
  final bool showLevel;
  final bool showEffects;
  final VoidCallback? onTap;
  
  const AnimatedCharacterAvatar({
    Key? key,
    required this.level,
    this.imageUrl,
    this.size = 120,
    this.showLevel = true,
    this.showEffects = true,
    this.onTap,
  }) : super(key: key);
  
  @override
  State<AnimatedCharacterAvatar> createState() => _AnimatedCharacterAvatarState();
}

class _AnimatedCharacterAvatarState extends State<AnimatedCharacterAvatar> 
    with TickerProviderStateMixin {
  late AnimationController _breathController;
  late AnimationController _glowController;
  late AnimationController _floatController;
  late Animation<double> _breathAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _floatAnimation;
  
  bool _isPressed = false;
  
  @override
  void initState() {
    super.initState();
    
    // 呼吸アニメーション
    _breathController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
    
    _breathAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _breathController,
      curve: Curves.easeInOut,
    ));
    
    // グロウアニメーション
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(
      begin: 0.3,
      end: 0.8,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
    
    // 浮遊アニメーション
    _floatController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();
    
    _floatAnimation = Tween<double>(
      begin: -5.0,
      end: 5.0,
    ).animate(CurvedAnimation(
      parent: _floatController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  void dispose() {
    _breathController.dispose();
    _glowController.dispose();
    _floatController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 背景グロウ効果
            if (widget.showEffects)
              AnimatedBuilder(
                animation: _glowAnimation,
                builder: (context, child) {
                  return Container(
                    width: widget.size * 1.5,
                    height: widget.size * 1.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _getLevelColor().withOpacity(_glowAnimation.value * 0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            
            // パーティクル効果
            if (widget.showEffects && widget.level >= 10)
              CustomPaint(
                size: Size(widget.size * 1.5, widget.size * 1.5),
                painter: _ParticlesPainter(
                  animation: _floatController,
                  color: _getLevelColor(),
                  particleCount: widget.level ~/ 10,
                ),
              ),
            
            // メインアバター
            AnimatedBuilder(
              animation: Listenable.merge([_breathAnimation, _floatAnimation]),
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _floatAnimation.value),
                  child: Transform.scale(
                    scale: _breathAnimation.value,
                    child: _buildAvatar(),
                  ),
                );
              },
            ),
            
            // レベル表示
            if (widget.showLevel)
              Positioned(
                bottom: 0,
                child: _buildLevelBadge(),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAvatar() {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: _getLevelColor(),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: _getLevelColor().withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          children: [
            // 背景グラデーション
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF2C1B47),
                    const Color(0xFF1A1A2E),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            
            // キャラクター画像またはピクセルアート
            if (widget.imageUrl != null)
              Image.network(
                widget.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _buildPixelCharacter(),
              )
            else
              _buildPixelCharacter(),
            
            // オーバーレイ効果
            if (widget.showEffects)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      _getLevelColor().withOpacity(0.1),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
          ],
        ),
      ),
    ).animate()
      .fadeIn(duration: 1.seconds)
      .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), duration: 500.ms);
  }
  
  Widget _buildPixelCharacter() {
    return CustomPaint(
      size: Size(widget.size, widget.size),
      painter: _PixelCharacterPainter(
        level: widget.level,
        primaryColor: _getLevelColor(),
      ),
    );
  }
  
  Widget _buildLevelBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: GameTheme.goldGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: GameTheme.primaryGold,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: GameTheme.primaryGold.withOpacity(0.6),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star,
            color: GameTheme.shadowBlack,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            'Lv.${widget.level}',
            style: TextStyle(
              color: GameTheme.shadowBlack,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    ).animate(onPlay: (controller) => controller.repeat())
      .shimmer(
        duration: 3.seconds,
        color: Colors.white.withOpacity(0.3),
      );
  }
  
  Color _getLevelColor() {
    if (widget.level >= 50) {
      return GameTheme.rarityMythic;
    } else if (widget.level >= 30) {
      return GameTheme.rarityLegendary;
    } else if (widget.level >= 20) {
      return GameTheme.rarityEpic;
    } else if (widget.level >= 10) {
      return GameTheme.rarityRare;
    } else {
      return GameTheme.rarityCommon;
    }
  }
}

class _PixelCharacterPainter extends CustomPainter {
  final int level;
  final Color primaryColor;
  
  _PixelCharacterPainter({
    required this.level,
    required this.primaryColor,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final pixelSize = size.width / 16;
    final paint = Paint()..style = PaintingStyle.fill;
    
    // 簡単なピクセルキャラクターを描画
    final pattern = _getCharacterPattern();
    
    for (int y = 0; y < pattern.length; y++) {
      for (int x = 0; x < pattern[y].length; x++) {
        if (pattern[y][x] > 0) {
          paint.color = _getPixelColor(pattern[y][x]);
          canvas.drawRect(
            Rect.fromLTWH(
              x * pixelSize,
              y * pixelSize,
              pixelSize,
              pixelSize,
            ),
            paint,
          );
        }
      }
    }
  }
  
  List<List<int>> _getCharacterPattern() {
    // レベルに応じて異なるパターンを返す
    return [
      [0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0],
      [0,0,0,1,2,2,2,2,2,2,1,0,0,0,0,0],
      [0,0,1,2,2,3,2,2,3,2,2,1,0,0,0,0],
      [0,0,1,2,2,2,2,2,2,2,2,1,0,0,0,0],
      [0,0,1,2,2,4,4,4,4,2,2,1,0,0,0,0],
      [0,0,0,1,2,2,2,2,2,2,1,0,0,0,0,0],
      [0,0,0,0,1,1,1,1,1,1,0,0,0,0,0,0],
      [0,0,0,1,5,5,5,5,5,5,1,0,0,0,0,0],
      [0,0,1,5,5,5,5,5,5,5,5,1,0,0,0,0],
      [0,1,5,5,5,5,5,5,5,5,5,5,1,0,0,0],
      [0,1,5,5,5,5,5,5,5,5,5,5,1,0,0,0],
      [0,0,1,5,5,5,5,5,5,5,5,1,0,0,0,0],
      [0,0,0,1,6,6,0,0,6,6,1,0,0,0,0,0],
      [0,0,0,1,6,6,0,0,6,6,1,0,0,0,0,0],
      [0,0,1,6,6,6,0,0,6,6,6,1,0,0,0,0],
      [0,0,1,1,1,1,0,0,1,1,1,1,0,0,0,0],
    ];
  }
  
  Color _getPixelColor(int value) {
    switch (value) {
      case 1: return Colors.black;
      case 2: return primaryColor.withOpacity(0.8);
      case 3: return Colors.white;
      case 4: return Colors.pink.shade100;
      case 5: return primaryColor;
      case 6: return Colors.grey.shade700;
      default: return Colors.transparent;
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ParticlesPainter extends CustomPainter {
  final Animation<double> animation;
  final Color color;
  final int particleCount;
  
  _ParticlesPainter({
    required this.animation,
    required this.color,
    this.particleCount = 3,
  }) : super(repaint: animation);
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..style = PaintingStyle.fill;
    
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 3;
    
    for (int i = 0; i < particleCount; i++) {
      final angle = (animation.value * 2 * math.pi) + (i * 2 * math.pi / particleCount);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      
      canvas.drawCircle(
        Offset(x, y),
        3 + (i * 0.5),
        paint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}