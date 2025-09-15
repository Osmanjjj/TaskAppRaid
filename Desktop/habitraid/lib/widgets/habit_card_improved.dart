import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../models/habit.dart';
import 'animated_progress_bar.dart';

class HabitCardImproved extends StatefulWidget {
  final Habit habit;
  final bool isCompleted;
  final int streak;
  final VoidCallback? onTap;
  final VoidCallback? onComplete;
  final bool showProgress;
  final int? completedCount;
  final bool canComplete;

  const HabitCardImproved({
    super.key,
    required this.habit,
    this.isCompleted = false,
    this.streak = 0,
    this.onTap,
    this.onComplete,
    this.showProgress = true,
    this.completedCount,
    this.canComplete = true,
  });

  @override
  State<HabitCardImproved> createState() => _HabitCardImprovedState();
}

class _HabitCardImprovedState extends State<HabitCardImproved>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _glowController;
  late AnimationController _completionController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _completionAnimation;

  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    
    _scaleController = AnimationController(
      duration: AppTheme.quickAnimation,
      vsync: this,
    );
    
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _completionController = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeInOut,
    ));

    _glowAnimation = Tween<double>(
      begin: 0.3,
      end: 0.8,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));

    _completionAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _completionController,
      curve: Curves.bounceOut,
    ));

    if (widget.isCompleted) {
      _completionController.forward();
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(HabitCardImproved oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isCompleted && widget.isCompleted) {
      _completionController.forward();
      _glowController.repeat(reverse: true);
      HapticFeedback.lightImpact();
    } else if (oldWidget.isCompleted && !widget.isCompleted) {
      _completionController.reverse();
      _glowController.stop();
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _glowController.dispose();
    _completionController.dispose();
    super.dispose();
  }

  Color _getHabitColor() {
    if (widget.isCompleted) return AppTheme.primaryGreen;
    if (widget.streak >= 30) return AppTheme.legendaryGold;
    if (widget.streak >= 14) return AppTheme.epicPurple;
    if (widget.streak >= 7) return AppTheme.rareBlue;
    return AppTheme.commonGray;
  }

  String _getStreakText() {
    if (widget.streak == 0) return 'Start your streak!';
    if (widget.streak == 1) return '1 day streak';
    if (widget.streak < 7) return '${widget.streak} days streak';
    if (widget.streak < 30) return '${widget.streak} days - Great!';
    return '${widget.streak} days - Legendary!';
  }

  Widget _buildStreakBadge() {
    if (widget.streak == 0) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getHabitColor(),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _getHabitColor().withOpacity(0.3),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            '${widget.streak}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardBadge() {
    final xpReward = _calculateXPReward();
    if (xpReward <= 0) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.goldColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.goldColor.withOpacity(0.3),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star,
            size: 16,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            '+$xpReward XP',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  int _calculateXPReward() {
    int baseXP = 10;
    if (widget.streak >= 30) baseXP += 15;
    else if (widget.streak >= 14) baseXP += 10;
    else if (widget.streak >= 7) baseXP += 5;
    
    return baseXP;
  }

  Widget _buildDifficultyStars() {
    final difficulty = widget.habit.difficulty ?? 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return Icon(
          index < difficulty ? Icons.star : Icons.star_border,
          size: 16,
          color: AppTheme.goldColor,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        _scaleController.forward();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _scaleController.reverse();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _scaleController.reverse();
      },
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                  if (widget.isCompleted)
                    AnimatedBuilder(
                      animation: _glowAnimation,
                      builder: (context, child) {
                        return BoxShadow(
                          color: AppTheme.primaryGreen.withOpacity(_glowAnimation.value),
                          blurRadius: 16,
                          spreadRadius: 2,
                        );
                      },
                    ),
                ],
              ),
              child: Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: widget.isCompleted
                        ? LinearGradient(
                            colors: [
                              AppTheme.primaryGreen.withOpacity(0.1),
                              Colors.white,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row with title and completion button
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.habit.name,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: widget.isCompleted 
                                          ? AppTheme.primaryGreen 
                                          : Colors.black87,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (widget.habit.description?.isNotEmpty == true)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        widget.habit.description!,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Completion button
                            if (widget.canComplete)
                              AnimatedBuilder(
                                animation: _completionAnimation,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: 1.0 + (_completionAnimation.value * 0.1),
                                    child: GestureDetector(
                                      onTap: widget.onComplete,
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: widget.isCompleted 
                                              ? AppTheme.primaryGreen 
                                              : Colors.grey[200],
                                          boxShadow: widget.isCompleted
                                              ? [
                                                  BoxShadow(
                                                    color: AppTheme.primaryGreen.withOpacity(0.4),
                                                    blurRadius: 8,
                                                    spreadRadius: 2,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Icon(
                                          widget.isCompleted 
                                              ? Icons.check_circle 
                                              : Icons.radio_button_unchecked,
                                          color: widget.isCompleted 
                                              ? Colors.white 
                                              : Colors.grey[400],
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Progress bar
                        if (widget.showProgress)
                          HabitProgressBar(
                            completed: widget.completedCount ?? (widget.isCompleted ? 1 : 0),
                            target: 1,
                            habitName: '',
                            isCompleted: widget.isCompleted,
                          ),
                        
                        const SizedBox(height: 12),
                        
                        // Bottom row with badges
                        Row(
                          children: [
                            _buildDifficultyStars(),
                            const Spacer(),
                            _buildStreakBadge(),
                            const SizedBox(width: 8),
                            _buildRewardBadge(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ハビット統計カード
class HabitStatsCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const HabitStatsCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.color = AppTheme.primaryGreen,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey[400],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 週間プログレスカード
class WeeklyProgressCard extends StatelessWidget {
  final List<bool> completionStatus; // 7日分
  final String habitName;

  const WeeklyProgressCard({
    super.key,
    required this.completionStatus,
    required this.habitName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            habitName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (index) {
              final days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
              final isCompleted = index < completionStatus.length 
                  ? completionStatus[index] 
                  : false;
              
              return Column(
                children: [
                  Text(
                    days[index],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted 
                          ? AppTheme.primaryGreen 
                          : Colors.grey[200],
                    ),
                    child: isCompleted
                        ? const Icon(
                            Icons.check,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}