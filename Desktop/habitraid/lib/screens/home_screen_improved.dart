import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../models/habit.dart';
import '../models/user.dart';
import '../models/crystal.dart';
import '../models/character.dart';
import '../theme/app_theme.dart';
import '../widgets/pixel_character_widget.dart';
import '../widgets/level_up_animation.dart';
import '../widgets/animated_progress_bar.dart';
import '../widgets/habit_card_improved.dart';
import '../widgets/level_badge.dart';
import '../widgets/floating_menu.dart';
import '../utils/level_calculator.dart';
import '../services/streak_service.dart';
import 'habits/habits_list_screen.dart';
import 'battle/battle_points_screen.dart';
import 'gacha_screen.dart';
import 'character_detail_screen.dart';
import 'character/character_screen.dart';
import 'guild_screen.dart';
import 'raid_screen.dart';
import 'ranking_screen.dart';
import 'chat_list_screen.dart';
import 'settings_screen.dart';
import 'profile_screen.dart';

class HomeScreenImproved extends StatefulWidget {
  const HomeScreenImproved({super.key});

  @override
  State<HomeScreenImproved> createState() => _HomeScreenImprovedState();
}

class _HomeScreenImprovedState extends State<HomeScreenImproved>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  User? _currentUser;
  List<Habit> _todayHabits = [];
  Crystal? _userCrystals;
  UserCharacter? _mainCharacter;
  bool _isLoading = true;
  Set<String> _completedHabitIds = {};
  Map<String, int> _habitStreaks = {};
  
  // Animation controllers
  late AnimationController _headerAnimationController;
  late AnimationController _cardAnimationController;
  late Animation<Offset> _headerSlideAnimation;
  late Animation<double> _cardFadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUserData();
    _loadCompletedHabits();
    _loadStreaks();
    _loadMainCharacter();
  }

  void _initializeAnimations() {
    _headerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _cardAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _headerSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _headerAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _cardFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _cardAnimationController,
      curve: Curves.easeOut,
    ));

    // Start animations
    _headerAnimationController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _cardAnimationController.forward();
    });
  }

  @override
  void dispose() {
    _headerAnimationController.dispose();
    _cardAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadMainCharacter() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      final response = await supabase
          .rpc('get_user_characters', params: {'p_user_id': userId});
      
      if (response != null && response is List && response.isNotEmpty) {
        final mainChar = response.firstWhere(
          (char) => char['is_main'] == true,
          orElse: () => response.first,
        );
        
        if (mounted) {
          setState(() {
            _mainCharacter = UserCharacter.fromJson(mainChar);
          });
        }
      }
    } catch (e) {
      print('メインキャラクター読み込みエラー: $e');
    }
  }

  Future<void> _loadStreaks() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      final streaks = <String, int>{};
      for (final habit in _todayHabits) {
        final streak = await StreakService.getHabitStreak(habit.id, userId);
        streaks[habit.id] = streak;
      }
      
      if (mounted) {
        setState(() {
          _habitStreaks = streaks;
        });
      }
    } catch (e) {
      print('ストリーク読み込みエラー: $e');
    }
  }

  Future<void> _loadCompletedHabits() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      final response = await supabase
          .from('habit_completions')
          .select('habit_id')
          .eq('user_id', userId)
          .gte('completed_at', startOfDay.toIso8601String())
          .lt('completed_at', endOfDay.toIso8601String());
      
      final completedIds = <String>{};
      for (final completion in response) {
        completedIds.add(completion['habit_id'] as String);
      }
      
      if (mounted) {
        setState(() {
          _completedHabitIds = completedIds;
        });
      }
    } catch (e) {
      print('完了習慣読み込みエラー: $e');
    }
  }

  Future<void> _loadUserData() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Load user data
      final userResponse = await supabase
          .from('users')
          .select('*')
          .eq('id', userId)
          .single();
      
      // Load habits
      final habitsResponse = await supabase
          .from('habits')
          .select('*')
          .eq('user_id', userId)
          .eq('is_active', true)
          .order('created_at');

      // Load crystals
      final crystalsResponse = await supabase
          .from('crystals')
          .select('*')
          .eq('user_id', userId)
          .single();

      if (mounted) {
        setState(() {
          _currentUser = User.fromJson(userResponse);
          _todayHabits = (habitsResponse as List)
              .map((json) => Habit.fromJson(json))
              .toList();
          _userCrystals = Crystal.fromJson(crystalsResponse);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('ユーザーデータ読み込みエラー: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _completeHabit(Habit habit) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      HapticFeedback.mediumImpact();

      if (_completedHabitIds.contains(habit.id)) {
        // Uncomplete
        await supabase
            .from('habit_completions')
            .delete()
            .eq('habit_id', habit.id)
            .eq('user_id', userId);
            
        setState(() {
          _completedHabitIds.remove(habit.id);
        });
      } else {
        // Complete
        await supabase
            .from('habit_completions')
            .insert({
          'habit_id': habit.id,
          'user_id': userId,
          'completed_at': DateTime.now().toIso8601String(),
        });
        
        setState(() {
          _completedHabitIds.add(habit.id);
        });
      }
      
      await _loadStreaks();
    } catch (e) {
      print('習慣完了エラー: $e');
    }
  }

  Widget _buildHeader() {
    return SlideTransition(
      position: _headerSlideAnimation,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryGreen,
              AppTheme.primaryGreen.withOpacity(0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryGreen.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Top row with greeting and notifications
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getGreeting(),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                      Text(
                        _currentUser?.username ?? 'Player',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      // Crystal count
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.diamond,
                              color: AppTheme.goldColor,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_userCrystals?.amount ?? 0}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Notification button
                      NotificationFloatingButton(
                        onPressed: () {
                          // Handle notifications
                        },
                        notificationCount: 3,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        heroTag: 'header_notification',
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Character and level display
              Row(
                children: [
                  // Character avatar
                  if (_mainCharacter != null)
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(40),
                        child: PixelCharacterWidget(
                          character: _mainCharacter!,
                          size: 80,
                        ),
                      ),
                    ),
                  
                  const SizedBox(width: 16),
                  
                  // Level and XP
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CompactLevelBadge(
                              level: _currentUser?.level ?? 1,
                              size: 40,
                              showGlow: true,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Level ${_currentUser?.level ?? 1}',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${_currentUser?.experience ?? 0} XP',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // XP Progress bar
                        XPProgressBar(
                          currentXP: _currentUser?.experience ?? 0,
                          requiredXP: LevelCalculator.getRequiredXPForNextLevel(
                            _currentUser?.level ?? 1,
                          ),
                          level: _currentUser?.level ?? 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildStatsCards() {
    return FadeTransition(
      opacity: _cardFadeAnimation,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: HabitStatsCard(
                title: 'Today\'s Progress',
                value: '${_completedHabitIds.length}/${_todayHabits.length}',
                subtitle: 'habits completed',
                icon: Icons.today,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HabitStatsCard(
                title: 'Current Streak',
                value: _getTotalStreak().toString(),
                subtitle: 'days active',
                icon: Icons.local_fire_department,
                color: AppTheme.legendaryGold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HabitStatsCard(
                title: 'This Week',
                value: '${_getWeeklyCompletion()}%',
                subtitle: 'completion rate',
                icon: Icons.analytics,
                color: AppTheme.rareBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _getTotalStreak() {
    return _habitStreaks.values.fold(0, (sum, streak) => sum + streak);
  }

  int _getWeeklyCompletion() {
    // This is a placeholder - implement actual weekly completion calculation
    return 85;
  }

  Widget _buildTodayHabits() {
    return FadeTransition(
      opacity: _cardFadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              'Today\'s Habits',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          if (_todayHabits.isEmpty)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey[300]!,
                  style: BorderStyle.solid,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.emoji_events,
                    size: 48,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No habits yet!',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start building healthy habits to level up your character.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...List.generate(_todayHabits.length, (index) {
              final habit = _todayHabits[index];
              final isCompleted = _completedHabitIds.contains(habit.id);
              final streak = _habitStreaks[habit.id] ?? 0;
              
              return AnimatedContainer(
                duration: Duration(milliseconds: 300 + (index * 100)),
                curve: Curves.easeOutCubic,
                child: HabitCardImproved(
                  habit: habit,
                  isCompleted: isCompleted,
                  streak: streak,
                  onComplete: () => _completeHabit(habit),
                  onTap: () {
                    // Navigate to habit detail
                  },
                ),
              );
            }),
          
          const SizedBox(height: 100), // Space for floating action button
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryGreen.withOpacity(0.1),
                Colors.white,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.bgLight,
              Colors.white,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomScrollView(
          slivers: [
            // Custom header
            SliverToBoxAdapter(
              child: _buildHeader(),
            ),
            
            // Stats cards
            SliverToBoxAdapter(
              child: _buildStatsCards(),
            ),
            
            // Today's habits
            SliverToBoxAdapter(
              child: _buildTodayHabits(),
            ),
          ],
        ),
      ),
      
      // Gaming floating action button
      floatingActionButton: GamingFloatingMenu(
        onAddHabit: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const HabitsListScreen(),
            ),
          );
        },
        onGacha: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GachaScreen(),
            ),
          );
        },
        onRaid: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RaidScreen(),
            ),
          );
        },
        onGuild: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GuildScreen(),
            ),
          );
        },
        onQuickActions: () {
          _showQuickActionsModal();
        },
      ),
      
      // Modern bottom navigation
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: AppTheme.primaryGreen,
        unselectedItemColor: Colors.grey[400],
        selectedFontSize: 12,
        unselectedFontSize: 10,
        iconSize: 24,
        onTap: _onNavItemTapped,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            activeIcon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.home,
                color: AppTheme.primaryGreen,
              ),
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            activeIcon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.list_alt,
                color: AppTheme.primaryGreen,
              ),
            ),
            label: 'Habits',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            activeIcon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.emoji_events,
                color: AppTheme.primaryGreen,
              ),
            ),
            label: 'Battles',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.casino),
            activeIcon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.casino,
                color: AppTheme.primaryGreen,
              ),
            ),
            label: 'Gacha',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            activeIcon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.person,
                color: AppTheme.primaryGreen,
              ),
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    
    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const HabitsListScreen(),
          ),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const BattlePointsScreen(),
          ),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const GachaScreen(),
          ),
        );
        break;
      case 4:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const ProfileScreen(),
          ),
        );
        break;
    }
  }

  void _showQuickActionsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            QuickActionButtons(
              onCompleteAll: () {
                // Complete all habits
                Navigator.pop(context);
              },
              onViewStats: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RankingScreen(),
                  ),
                );
              },
              onSettings: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
              onShare: () {
                Navigator.pop(context);
                // Implement share functionality
              },
            ),
          ],
        ),
      ),
    );
  }
}