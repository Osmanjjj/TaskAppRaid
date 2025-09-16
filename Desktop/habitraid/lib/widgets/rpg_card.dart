import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/game_theme.dart';

class RPGCard extends StatefulWidget {
  final Widget child;
  final String? rarity;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final bool showGlow;
  final bool isInteractive;
  
  const RPGCard({
    Key? key,
    required this.child,
    this.rarity,
    this.onTap,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.showGlow = true,
    this.isInteractive = true,
  }) : super(key: key);
  
  @override
  State<RPGCard> createState() => _RPGCardState();
}

class _RPGCardState extends State<RPGCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isHovered = false;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.isInteractive ? (_) => setState(() => _isHovered = true) : null,
      onTapUp: widget.isInteractive ? (_) => setState(() => _isHovered = false) : null,
      onTapCancel: widget.isInteractive ? () => setState(() => _isHovered = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.width,
        height: widget.height,
        margin: widget.margin,
        transform: _isHovered 
          ? (Matrix4.identity()..scale(0.98))
          : Matrix4.identity(),
        child: Stack(
          children: [
            // ベースカード
            Container(
              decoration: _getCardDecoration(),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    // 背景パターン
                    if (widget.rarity != null)
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _PatternPainter(
                            rarity: widget.rarity!,
                            animation: _controller,
                          ),
                        ),
                      ),
                    
                    // コンテンツ
                    Container(
                      padding: widget.padding ?? const EdgeInsets.all(16),
                      child: widget.child,
                    ),
                    
                    // レアリティインジケーター
                    if (widget.rarity != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _RarityIndicator(rarity: widget.rarity!),
                      ),
                  ],
                ),
              ),
            ),
            
            // グロウエフェクト
            if (widget.showGlow && widget.rarity == 'legendary')
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: GameTheme.rarityLegendary.withOpacity(
                                0.3 + (0.2 * _controller.value),
                              ),
                              blurRadius: 20 + (10 * _controller.value),
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ).animate()
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.1, end: 0, duration: 500.ms),
    );
  }
  
  BoxDecoration _getCardDecoration() {
    if (widget.rarity != null) {
      return GameTheme.getRarityDecoration(widget.rarity!);
    }
    
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [
          const Color(0xFF2A2A3E),
          const Color(0xFF1C1C2E),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: Colors.white.withOpacity(0.1),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

class _RarityIndicator extends StatelessWidget {
  final String rarity;
  
  const _RarityIndicator({
    Key? key,
    required this.rarity,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final color = _getRarityColor();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getRarityIcon(),
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            rarity.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    ).animate(onPlay: (controller) => controller.repeat())
      .shimmer(
        duration: 2.seconds,
        color: color.withOpacity(0.3),
      );
  }
  
  Color _getRarityColor() {
    switch (rarity.toLowerCase()) {
      case 'common':
        return GameTheme.rarityCommon;
      case 'rare':
        return GameTheme.rarityRare;
      case 'epic':
        return GameTheme.rarityEpic;
      case 'legendary':
        return GameTheme.rarityLegendary;
      case 'mythic':
        return GameTheme.rarityMythic;
      default:
        return GameTheme.rarityCommon;
    }
  }
  
  IconData _getRarityIcon() {
    switch (rarity.toLowerCase()) {
      case 'common':
        return Icons.circle_outlined;
      case 'rare':
        return Icons.diamond_outlined;
      case 'epic':
        return Icons.star_outline;
      case 'legendary':
        return Icons.auto_awesome;
      case 'mythic':
        return Icons.whatshot;
      default:
        return Icons.circle_outlined;
    }
  }
}

class _PatternPainter extends CustomPainter {
  final String rarity;
  final Animation<double> animation;
  
  _PatternPainter({
    required this.rarity,
    required this.animation,
  }) : super(repaint: animation);
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    
    Color patternColor;
    switch (rarity.toLowerCase()) {
      case 'legendary':
        patternColor = GameTheme.rarityLegendary.withOpacity(0.1);
        _drawHexPattern(canvas, size, paint..color = patternColor);
        break;
      case 'mythic':
        patternColor = GameTheme.rarityMythic.withOpacity(0.1);
        _drawFlamePattern(canvas, size, paint..color = patternColor);
        break;
      case 'epic':
        patternColor = GameTheme.rarityEpic.withOpacity(0.1);
        _drawStarPattern(canvas, size, paint..color = patternColor);
        break;
      default:
        patternColor = Colors.white.withOpacity(0.05);
        _drawDiagonalLines(canvas, size, paint..color = patternColor);
    }
  }
  
  void _drawHexPattern(Canvas canvas, Size size, Paint paint) {
    const hexSize = 20.0;
    final rows = (size.height / hexSize).ceil() + 1;
    final cols = (size.width / hexSize).ceil() + 1;
    
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final x = col * hexSize * 1.5;
        final y = row * hexSize * 1.732 + (col % 2 == 1 ? hexSize * 0.866 : 0);
        
        if (x < size.width + hexSize && y < size.height + hexSize) {
          _drawHexagon(canvas, Offset(x, y), hexSize / 2, paint);
        }
      }
    }
  }
  
  void _drawHexagon(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (i * 60 - 30) * 3.14159 / 180;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }
  
  void _drawStarPattern(Canvas canvas, Size size, Paint paint) {
    const starSize = 15.0;
    final rows = (size.height / (starSize * 2)).ceil();
    final cols = (size.width / (starSize * 2)).ceil();
    
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final x = col * starSize * 2 + starSize;
        final y = row * starSize * 2 + starSize;
        _drawStar(canvas, Offset(x, y), starSize / 2, paint);
      }
    }
  }
  
  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final angle = (i * 36 - 90) * 3.14159 / 180;
      final r = i % 2 == 0 ? radius : radius / 2;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }
  
  void _drawFlamePattern(Canvas canvas, Size size, Paint paint) {
    final path = Path();
    const waveHeight = 20.0;
    const waveLength = 40.0;
    
    for (double x = 0; x <= size.width; x += 2) {
      final y = size.height - waveHeight * math.sin((x / waveLength + animation.value * 2) * 3.14159);
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    
    canvas.drawPath(path, paint);
  }
  
  void _drawDiagonalLines(Canvas canvas, Size size, Paint paint) {
    const spacing = 20.0;
    final lines = ((size.width + size.height) / spacing).ceil();
    
    for (int i = 0; i < lines; i++) {
      final start = Offset(i * spacing - size.height, size.height);
      final end = Offset(i * spacing, 0);
      canvas.drawLine(start, end, paint);
    }
  }
  
  @override
  bool shouldRepaint(_PatternPainter oldDelegate) {
    return oldDelegate.rarity != rarity;
  }
}

import 'dart:math' as math;