import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AnimatedProgressBar extends StatefulWidget {
  final double progress;
  final String label;
  final Color? primaryColor;
  final Color? backgroundColor;
  final double height;
  final Duration animationDuration;
  final bool showPercentage;
  final bool showGlow;
  final String? suffix;
  
  const AnimatedProgressBar({
    super.key,
    required this.progress,
    this.label = '',
    this.primaryColor,
    this.backgroundColor,
    this.height = 8.0,
    this.animationDuration = const Duration(milliseconds: 800),
    this.showPercentage = false,
    this.showGlow = false,
    this.suffix,
  });

  @override
  State<AnimatedProgressBar> createState() => _AnimatedProgressBarState();
}

class _AnimatedProgressBarState extends State<AnimatedProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: widget.progress.clamp(0.0, 1.0),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _progressAnimation = Tween<double>(
        begin: _progressAnimation.value,
        end: widget.progress.clamp(0.0, 1.0),
      ).animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ));
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getProgressColor() {
    if (widget.primaryColor != null) return widget.primaryColor!;
    
    final progress = widget.progress;
    if (progress >= 1.0) return AppTheme.legendaryGold;
    if (progress >= 0.8) return AppTheme.epicPurple;
    if (progress >= 0.6) return AppTheme.rareBlue;
    if (progress >= 0.4) return AppTheme.primaryGreen;
    return AppTheme.commonGray;
  }

  @override
  Widget build(BuildContext context) {
    final progressColor = _getProgressColor();
    final bgColor = widget.backgroundColor ?? 
                   progressColor.withOpacity(0.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label.isNotEmpty || widget.showPercentage)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (widget.label.isNotEmpty)
                  Text(
                    widget.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                if (widget.showPercentage)
                  AnimatedBuilder(
                    animation: _progressAnimation,
                    builder: (context, child) {
                      final percentage = (_progressAnimation.value * 100).round();
                      return Text(
                        '$percentage%${widget.suffix ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: progressColor,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.height / 2),
            color: bgColor,
            boxShadow: widget.showGlow
                ? [
                    BoxShadow(
                      color: progressColor.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return Stack(
                children: [
                  // Background
                  Container(
                    width: double.infinity,
                    height: widget.height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.height / 2),
                      color: bgColor,
                    ),
                  ),
                  // Progress
                  FractionallySizedBox(
                    widthFactor: _progressAnimation.value,
                    child: Container(
                      height: widget.height,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(widget.height / 2),
                        gradient: LinearGradient(
                          colors: [
                            progressColor,
                            progressColor.withOpacity(0.8),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: widget.showGlow
                            ? [
                                BoxShadow(
                                  color: progressColor.withOpacity(0.5),
                                  blurRadius: 4,
                                  spreadRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                  // Shimmer effect for high progress
                  if (_progressAnimation.value > 0.8)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(widget.height / 2),
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white.withOpacity(0.3),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.5, 1.0],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        child: FractionallySizedBox(
                          widthFactor: _progressAnimation.value,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// XPバー専用ウィジェット
class XPProgressBar extends StatelessWidget {
  final int currentXP;
  final int requiredXP;
  final int level;
  
  const XPProgressBar({
    super.key,
    required this.currentXP,
    required this.requiredXP,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    final progress = requiredXP > 0 ? currentXP / requiredXP : 0.0;
    
    return AnimatedProgressBar(
      progress: progress,
      label: 'Level $level',
      height: 12.0,
      showPercentage: true,
      showGlow: true,
      primaryColor: AppTheme.getLevelColor(level),
      suffix: ' XP',
      animationDuration: const Duration(milliseconds: 1200),
    );
  }
}

// ハビットプログレス専用ウィジェット
class HabitProgressBar extends StatelessWidget {
  final int completed;
  final int target;
  final String habitName;
  final bool isCompleted;
  
  const HabitProgressBar({
    super.key,
    required this.completed,
    required this.target,
    required this.habitName,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target > 0 ? completed / target : 0.0;
    
    return AnimatedProgressBar(
      progress: progress,
      label: habitName,
      height: 10.0,
      showPercentage: true,
      primaryColor: isCompleted 
          ? AppTheme.primaryGreen 
          : AppTheme.commonGray,
      showGlow: isCompleted,
      animationDuration: const Duration(milliseconds: 600),
    );
  }
}

// レイドボス体力バー
class BossHealthBar extends StatelessWidget {
  final int currentHP;
  final int maxHP;
  final String bossName;
  
  const BossHealthBar({
    super.key,
    required this.currentHP,
    required this.maxHP,
    required this.bossName,
  });

  @override
  Widget build(BuildContext context) {
    final progress = maxHP > 0 ? currentHP / maxHP : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                bossName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.mythicRed,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$currentHP / $maxHP HP',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedProgressBar(
            progress: progress,
            height: 16.0,
            primaryColor: AppTheme.mythicRed,
            backgroundColor: AppTheme.mythicRed.withOpacity(0.2),
            showGlow: true,
            animationDuration: const Duration(milliseconds: 400),
          ),
        ],
      ),
    );
  }
}