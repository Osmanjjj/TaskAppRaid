import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'animated_progress_bar.dart';

class LevelBadge extends StatefulWidget {
  final int level;
  final int currentXP;
  final int requiredXP;
  final bool showProgress;
  final bool showTitle;
  final double size;
  final VoidCallback? onTap;
  final bool animate;

  const LevelBadge({
    super.key,
    required this.level,
    this.currentXP = 0,
    this.requiredXP = 100,
    this.showProgress = true,
    this.showTitle = true,
    this.size = 80.0,
    this.onTap,
    this.animate = true,
  });

  @override
  State<LevelBadge> createState() => _LevelBadgeState();
}

class _LevelBadgeState extends State<LevelBadge>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _rotationController;
  late AnimationController _scaleController;
  late Animation<double> _glowAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 10000),
      vsync: this,
    );
    
    _scaleController = AnimationController(
      duration: AppTheme.quickAnimation,
      vsync: this,
    );

    _glowAnimation = Tween<double>(
      begin: 0.3,
      end: 0.8,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    if (widget.animate) {
      _glowController.repeat(reverse: true);
      _rotationController.repeat();
    }
  }

  @override
  void didUpdateWidget(LevelBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      _playLevelUpAnimation();
    }
  }

  void _playLevelUpAnimation() {
    HapticFeedback.mediumImpact();
    _scaleController.forward().then((_) {
      _scaleController.reverse();
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    _rotationController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Color _getLevelColor() {
    return AppTheme.getLevelColor(widget.level);
  }

  String _getLevelTitle() {
    if (widget.level >= 100) return 'Legendary Master';
    if (widget.level >= 75) return 'Grand Master';
    if (widget.level >= 50) return 'Expert';
    if (widget.level >= 25) return 'Veteran';
    if (widget.level >= 10) return 'Warrior';
    return 'Novice';
  }

  @override
  Widget build(BuildContext context) {
    final levelColor = _getLevelColor();
    
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap?.call();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_glowAnimation, _scaleAnimation]),
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Level badge circle
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        levelColor,
                        levelColor.withOpacity(0.8),
                      ],
                      stops: const [0.7, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: levelColor.withOpacity(_glowAnimation.value),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Rotating background pattern
                      if (widget.level >= 25)
                        AnimatedBuilder(
                          animation: _rotationAnimation,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _rotationAnimation.value * 2 * 3.14159,
                              child: Container(
                                width: widget.size * 0.8,
                                height: widget.size * 0.8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      
                      // Level text
                      Container(
                        width: widget.size * 0.7,
                        height: widget.size * 0.7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.9),
                          border: Border.all(
                            color: levelColor,
                            width: 3,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '${widget.level}',
                            style: TextStyle(
                              fontSize: widget.size * 0.25,
                              fontWeight: FontWeight.bold,
                              color: levelColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Title and progress
                if (widget.showTitle || widget.showProgress) ...[
                  const SizedBox(height: 8),
                  
                  if (widget.showTitle)
                    Text(
                      _getLevelTitle(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: levelColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  
                  if (widget.showProgress) ...[
                    const SizedBox(height: 4),
                    SizedBox(
                      width: widget.size * 1.5,
                      child: XPProgressBar(
                        currentXP: widget.currentXP,
                        requiredXP: widget.requiredXP,
                        level: widget.level,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

// コンパクトレベル表示
class CompactLevelBadge extends StatelessWidget {
  final int level;
  final double size;
  final bool showGlow;

  const CompactLevelBadge({
    super.key,
    required this.level,
    this.size = 32.0,
    this.showGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    final levelColor = AppTheme.getLevelColor(level);
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            levelColor,
            levelColor.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: levelColor.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Center(
        child: Text(
          '$level',
          style: TextStyle(
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

// レベルアップエフェクト付きバッジ
class AnimatedLevelBadge extends StatefulWidget {
  final int level;
  final int currentXP;
  final int requiredXP;
  final bool triggerLevelUp;

  const AnimatedLevelBadge({
    super.key,
    required this.level,
    this.currentXP = 0,
    this.requiredXP = 100,
    this.triggerLevelUp = false,
  });

  @override
  State<AnimatedLevelBadge> createState() => _AnimatedLevelBadgeState();
}

class _AnimatedLevelBadgeState extends State<AnimatedLevelBadge>
    with TickerProviderStateMixin {
  late AnimationController _levelUpController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    
    _levelUpController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.5,
    ).animate(CurvedAnimation(
      parent: _levelUpController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    ));

    _opacityAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _levelUpController,
      curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
    ));
  }

  @override
  void didUpdateWidget(AnimatedLevelBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerLevelUp && !oldWidget.triggerLevelUp) {
      _playLevelUpEffect();
    }
  }

  void _playLevelUpEffect() {
    HapticFeedback.heavyImpact();
    _levelUpController.forward().then((_) {
      _levelUpController.reset();
    });
  }

  @override
  void dispose() {
    _levelUpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Main level badge
        LevelBadge(
          level: widget.level,
          currentXP: widget.currentXP,
          requiredXP: widget.requiredXP,
          size: 100,
        ),
        
        // Level up effect
        AnimatedBuilder(
          animation: _levelUpController,
          builder: (context, child) {
            if (!_levelUpController.isAnimating) {
              return const SizedBox.shrink();
            }
            
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Opacity(
                opacity: _opacityAnimation.value,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.goldColor,
                      width: 4,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'LEVEL UP!',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.goldColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// レベル統計カード
class LevelStatsCard extends StatelessWidget {
  final int level;
  final int totalXP;
  final int currentXP;
  final int requiredXP;
  final String playerName;

  const LevelStatsCard({
    super.key,
    required this.level,
    required this.totalXP,
    required this.currentXP,
    required this.requiredXP,
    this.playerName = 'Player',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.getLevelColor(level).withOpacity(0.1),
            Colors.white,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: AppTheme.getLevelColor(level).withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CompactLevelBadge(
                level: level,
                size: 50,
                showGlow: true,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playerName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Level $level',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.getLevelColor(level),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Text(
            'Experience Points',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          
          const SizedBox(height: 8),
          
          XPProgressBar(
            currentXP: currentXP,
            requiredXP: requiredXP,
            level: level,
          ),
          
          const SizedBox(height: 8),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${totalXP.toString()} XP',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              Text(
                'Next: ${requiredXP - currentXP} XP',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}