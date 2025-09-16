import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/game_theme.dart';

class GameButton extends StatefulWidget {
  final String text;
  final VoidCallback onPressed;
  final ButtonStyle style;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  
  const GameButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.style = ButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 56,
  }) : super(key: key);
  
  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _controller.forward();
  }
  
  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
  }
  
  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scale = 1.0 - (_controller.value * 0.05);
          
          return Transform.scale(
            scale: scale,
            child: Container(
              width: widget.width,
              height: widget.height,
              decoration: _getDecoration(),
              child: Stack(
                children: [
                  // グロウエフェクト
                  if (widget.style == ButtonStyle.legendary)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            colors: [
                              GameTheme.primaryGold.withOpacity(0.3),
                              Colors.transparent,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ).animate(onPlay: (controller) => controller.repeat())
                        .shimmer(duration: 2.seconds, color: GameTheme.primaryGold.withOpacity(0.2)),
                    ),
                  
                  // メインコンテンツ
                  Center(
                    child: widget.isLoading
                      ? const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, color: _getTextColor(), size: 20),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              widget.text,
                              style: TextStyle(
                                color: _getTextColor(),
                                fontSize: _getFontSize(),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                shadows: _getTextShadows(),
                              ),
                            ),
                          ],
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).animate()
      .fadeIn(duration: 300.ms)
      .slideY(begin: 0.2, end: 0, duration: 300.ms);
  }
  
  BoxDecoration _getDecoration() {
    switch (widget.style) {
      case ButtonStyle.primary:
        return BoxDecoration(
          gradient: GameTheme.goldGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: GameTheme.primaryGold.withOpacity(_isPressed ? 0.3 : 0.5),
              blurRadius: _isPressed ? 8 : 16,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        );
        
      case ButtonStyle.secondary:
        return BoxDecoration(
          gradient: GameTheme.cosmicGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: GameTheme.cosmicPurple.withOpacity(_isPressed ? 0.3 : 0.5),
              blurRadius: _isPressed ? 8 : 16,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        );
        
      case ButtonStyle.danger:
        return BoxDecoration(
          gradient: GameTheme.fireGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: GameTheme.deepRed.withOpacity(_isPressed ? 0.3 : 0.5),
              blurRadius: _isPressed ? 8 : 16,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        );
        
      case ButtonStyle.legendary:
        return BoxDecoration(
          gradient: LinearGradient(
            colors: [
              GameTheme.rarityLegendary,
              GameTheme.rarityLegendary.withOpacity(0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: GameTheme.primaryGold,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: GameTheme.rarityLegendary.withOpacity(_isPressed ? 0.5 : 0.8),
              blurRadius: _isPressed ? 12 : 24,
              spreadRadius: _isPressed ? 1 : 3,
            ),
          ],
        );
        
      case ButtonStyle.glass:
        return BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(_isPressed ? 0.2 : 0.3),
              blurRadius: _isPressed ? 8 : 16,
              offset: Offset(0, _isPressed ? 2 : 4),
            ),
          ],
        );
    }
  }
  
  Color _getTextColor() {
    switch (widget.style) {
      case ButtonStyle.primary:
        return GameTheme.shadowBlack;
      case ButtonStyle.glass:
        return Colors.white;
      default:
        return Colors.white;
    }
  }
  
  double _getFontSize() {
    switch (widget.style) {
      case ButtonStyle.legendary:
        return 18;
      default:
        return 16;
    }
  }
  
  List<Shadow>? _getTextShadows() {
    switch (widget.style) {
      case ButtonStyle.legendary:
        return [
          Shadow(
            color: GameTheme.primaryGold.withOpacity(0.5),
            blurRadius: 10,
          ),
        ];
      case ButtonStyle.glass:
        return [
          const Shadow(
            color: Colors.black26,
            blurRadius: 4,
          ),
        ];
      default:
        return null;
    }
  }
}

enum ButtonStyle {
  primary,
  secondary,
  danger,
  legendary,
  glass,
}