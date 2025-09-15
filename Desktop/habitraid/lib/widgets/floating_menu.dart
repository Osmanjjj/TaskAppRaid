import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class FloatingMenu extends StatefulWidget {
  final List<FloatingMenuOption> options;
  final VoidCallback? onMainButtonPressed;
  final IconData mainIcon;
  final Color? mainColor;
  final String? heroTag;
  final bool initiallyExpanded;

  const FloatingMenu({
    super.key,
    required this.options,
    this.onMainButtonPressed,
    this.mainIcon = Icons.add,
    this.mainColor,
    this.heroTag,
    this.initiallyExpanded = false,
  });

  @override
  State<FloatingMenu> createState() => _FloatingMenuState();
}

class _FloatingMenuState extends State<FloatingMenu>
    with TickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _expandController;
  late AnimationController _rotationController;
  late Animation<double> _expandAnimation;
  late Animation<double> _rotationAnimation;
  
  @override
  void initState() {
    super.initState();
    
    _expandController = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );
    
    _rotationController = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );

    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.fastOutSlowIn,
    );

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 0.75, // 270 degrees
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.easeInOut,
    ));

    _isExpanded = widget.initiallyExpanded;
    if (_isExpanded) {
      _expandController.value = 1.0;
      _rotationController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    
    HapticFeedback.lightImpact();
    
    if (_isExpanded) {
      _expandController.forward();
      _rotationController.forward();
    } else {
      _expandController.reverse();
      _rotationController.reverse();
    }
  }

  Widget _buildMenuOption(FloatingMenuOption option, int index) {
    final delay = index * 0.1;
    
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        final animationValue = (_expandAnimation.value - delay).clamp(0.0, 1.0);
        final slideAnimation = CurvedAnimation(
          parent: AlwaysStoppedAnimation(animationValue),
          curve: Curves.fastOutSlowIn,
        );
        
        return Transform.scale(
          scale: slideAnimation.value,
          child: Transform.translate(
            offset: Offset(
              0,
              -60.0 * (index + 1) * slideAnimation.value,
            ),
            child: Opacity(
              opacity: slideAnimation.value,
              child: FloatingActionButton.small(
                heroTag: '${widget.heroTag ?? 'floating_menu'}_$index',
                backgroundColor: option.backgroundColor ?? AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                elevation: 4,
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  option.onPressed();
                  if (option.closeMenuAfterAction) {
                    _toggleExpanded();
                  }
                },
                child: Icon(option.icon, size: 20),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuLabel(FloatingMenuOption option, int index) {
    final delay = index * 0.1;
    
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        final animationValue = (_expandAnimation.value - delay).clamp(0.0, 1.0);
        final slideAnimation = CurvedAnimation(
          parent: AlwaysStoppedAnimation(animationValue),
          curve: Curves.fastOutSlowIn,
        );
        
        return Transform.scale(
          scale: slideAnimation.value,
          child: Transform.translate(
            offset: Offset(
              0,
              -60.0 * (index + 1) * slideAnimation.value,
            ),
            child: Opacity(
              opacity: slideAnimation.value,
              child: Container(
                margin: const EdgeInsets.only(right: 16, bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  option.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        // Background overlay when expanded
        if (_isExpanded)
          AnimatedBuilder(
            animation: _expandAnimation,
            builder: (context, child) {
              return Positioned.fill(
                child: GestureDetector(
                  onTap: _toggleExpanded,
                  child: Container(
                    color: Colors.black.withOpacity(
                      0.3 * _expandAnimation.value,
                    ),
                  ),
                ),
              );
            },
          ),
        
        // Menu options with labels
        ...widget.options.asMap().entries.map((entry) {
          final index = entry.key;
          final option = entry.value;
          
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildMenuLabel(option, index),
              _buildMenuOption(option, index),
            ],
          );
        }),
        
        // Main floating action button
        AnimatedBuilder(
          animation: _rotationAnimation,
          builder: (context, child) {
            return Transform.rotate(
              angle: _rotationAnimation.value * 2 * 3.14159,
              child: FloatingActionButton(
                heroTag: widget.heroTag ?? 'floating_menu_main',
                backgroundColor: widget.mainColor ?? AppTheme.goldColor,
                foregroundColor: Colors.white,
                elevation: _isExpanded ? 8 : 6,
                onPressed: () {
                  if (widget.onMainButtonPressed != null) {
                    widget.onMainButtonPressed!();
                  } else {
                    _toggleExpanded();
                  }
                },
                child: AnimatedSwitcher(
                  duration: AppTheme.quickAnimation,
                  child: Icon(
                    _isExpanded ? Icons.close : widget.mainIcon,
                    key: ValueKey(_isExpanded),
                    size: 28,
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

// フローティングメニューオプション
class FloatingMenuOption {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final bool closeMenuAfterAction;

  const FloatingMenuOption({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.backgroundColor,
    this.closeMenuAfterAction = true,
  });
}

// ゲーミングスタイルのフローティングメニュー
class GamingFloatingMenu extends StatefulWidget {
  final VoidCallback? onAddHabit;
  final VoidCallback? onQuickActions;
  final VoidCallback? onGacha;
  final VoidCallback? onRaid;
  final VoidCallback? onGuild;

  const GamingFloatingMenu({
    super.key,
    this.onAddHabit,
    this.onQuickActions,
    this.onGacha,
    this.onRaid,
    this.onGuild,
  });

  @override
  State<GamingFloatingMenu> createState() => _GamingFloatingMenuState();
}

class _GamingFloatingMenuState extends State<GamingFloatingMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = <FloatingMenuOption>[
      if (widget.onGuild != null)
        FloatingMenuOption(
          icon: Icons.groups,
          label: 'Guild',
          backgroundColor: AppTheme.epicPurple,
          onPressed: widget.onGuild!,
        ),
      if (widget.onRaid != null)
        FloatingMenuOption(
          icon: Icons.people,
          label: 'Raid Battle',
          backgroundColor: AppTheme.mythicRed,
          onPressed: widget.onRaid!,
        ),
      if (widget.onGacha != null)
        FloatingMenuOption(
          icon: Icons.casino,
          label: 'Gacha',
          backgroundColor: AppTheme.legendaryGold,
          onPressed: widget.onGacha!,
        ),
      if (widget.onQuickActions != null)
        FloatingMenuOption(
          icon: Icons.flash_on,
          label: 'Quick Actions',
          backgroundColor: AppTheme.rareBlue,
          onPressed: widget.onQuickActions!,
        ),
      if (widget.onAddHabit != null)
        FloatingMenuOption(
          icon: Icons.add_task,
          label: 'Add Habit',
          backgroundColor: AppTheme.primaryGreen,
          onPressed: widget.onAddHabit!,
        ),
    ];

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: FloatingMenu(
            options: options,
            mainIcon: Icons.menu,
            mainColor: AppTheme.goldColor,
            heroTag: 'gaming_menu',
          ),
        );
      },
    );
  }
}

// 通知付きフローティングボタン
class NotificationFloatingButton extends StatefulWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final Color? backgroundColor;
  final int notificationCount;
  final String? heroTag;

  const NotificationFloatingButton({
    super.key,
    required this.onPressed,
    this.icon = Icons.notifications,
    this.backgroundColor,
    this.notificationCount = 0,
    this.heroTag,
  });

  @override
  State<NotificationFloatingButton> createState() => _NotificationFloatingButtonState();
}

class _NotificationFloatingButtonState extends State<NotificationFloatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _bounceAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    ));
  }

  @override
  void didUpdateWidget(NotificationFloatingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notificationCount > oldWidget.notificationCount) {
      _bounceController.forward().then((_) {
        _bounceController.reverse();
      });
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        AnimatedBuilder(
          animation: _bounceAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _bounceAnimation.value,
              child: FloatingActionButton(
                heroTag: widget.heroTag ?? 'notification_fab',
                backgroundColor: widget.backgroundColor ?? AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                onPressed: widget.onPressed,
                child: Icon(widget.icon),
              ),
            );
          },
        ),
        if (widget.notificationCount > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.mythicRed,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.mythicRed.withOpacity(0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Text(
                widget.notificationCount > 99 
                    ? '99+' 
                    : '${widget.notificationCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

// クイックアクションボタン群
class QuickActionButtons extends StatelessWidget {
  final VoidCallback? onCompleteAll;
  final VoidCallback? onViewStats;
  final VoidCallback? onSettings;
  final VoidCallback? onShare;

  const QuickActionButtons({
    super.key,
    this.onCompleteAll,
    this.onViewStats,
    this.onSettings,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onShare != null)
          FloatingActionButton.small(
            heroTag: 'share_fab',
            backgroundColor: AppTheme.rareBlue,
            foregroundColor: Colors.white,
            onPressed: onShare,
            child: const Icon(Icons.share, size: 18),
          ),
        if (onShare != null) const SizedBox(width: 8),
        
        if (onSettings != null)
          FloatingActionButton.small(
            heroTag: 'settings_fab',
            backgroundColor: AppTheme.commonGray,
            foregroundColor: Colors.white,
            onPressed: onSettings,
            child: const Icon(Icons.settings, size: 18),
          ),
        if (onSettings != null) const SizedBox(width: 8),
        
        if (onViewStats != null)
          FloatingActionButton.small(
            heroTag: 'stats_fab',
            backgroundColor: AppTheme.epicPurple,
            foregroundColor: Colors.white,
            onPressed: onViewStats,
            child: const Icon(Icons.bar_chart, size: 18),
          ),
        if (onViewStats != null) const SizedBox(width: 8),
        
        if (onCompleteAll != null)
          FloatingActionButton.small(
            heroTag: 'complete_all_fab',
            backgroundColor: AppTheme.primaryGreen,
            foregroundColor: Colors.white,
            onPressed: onCompleteAll,
            child: const Icon(Icons.done_all, size: 18),
          ),
      ],
    );
  }
}