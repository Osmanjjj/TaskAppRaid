import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:developer' as dev;
import '../main.dart';
import '../models/habit.dart';
import '../models/user.dart';
import '../models/crystal.dart';
import 'habits_screen.dart';
import 'battle_screen.dart';
import 'gacha_screen.dart';
import 'character_screen.dart';
import 'guild_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  User? _currentUser;
  List<Habit> _todayHabits = [];
  Crystal? _userCrystals;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    dev.log('HomeScreen initState called', name: 'HomeScreen');
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        dev.log('No user ID found', name: 'HomeScreen');
        setState(() => _isLoading = false);
        return;
      }
      
      dev.log('Loading data for user: $userId', name: 'HomeScreen');

      // ユーザー情報を取得
      final userResponse = await supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();
      
      if (userResponse != null) {
        _currentUser = User.fromJson(userResponse);
      }

      // 習慣を取得（習慣管理画面と同じクエリを使用）
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      if (habitsResponse != null) {
        _todayHabits = (habitsResponse as List)
            .map((e) => Habit.fromJson(e))
            .toList();
        
        dev.log('Loaded ${_todayHabits.length} habits for home screen', name: 'HomeScreen');
        
        // デバッグ用に習慣の詳細をログ出力
        for (var habit in _todayHabits) {
          dev.log('Habit: ${habit.title}, Active: ${habit.isActive}', name: 'HomeScreen');
        }
      } else {
        _todayHabits = [];
        dev.log('No habits response received', name: 'HomeScreen');
      }

      // 結晶情報を取得
      final crystalResponse = await supabase
          .from('crystals')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      if (crystalResponse != null) {
        _userCrystals = Crystal.fromJson(crystalResponse);
      } else {
        // 結晶データがない場合は作成
        await supabase.from('crystals').insert({
          'user_id': userId,
          'blue_crystals': 0,
          'green_crystals': 0,
          'gold_crystals': 0,
          'rainbow_crystals': 0,
        });
      }
    } catch (e) {
      dev.log('Error loading user data: $e', name: 'HomeScreen', error: e);
      _todayHabits = [];
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildStatusCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.blue[700]!, Colors.blue[500]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Text(
                    _currentUser?.username.substring(0, 1).toUpperCase() ?? 'U',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[700],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentUser?.username ?? 'ユーザー',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.yellow, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            'Lv.${_currentUser?.level ?? 1}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.local_fire_department, color: Colors.orange, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${_currentUser?.totalPoints ?? 0} pts',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              '結晶',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCrystalBadge('💎', _userCrystals?.blueCrystals ?? 0, Colors.blue[300]!),
                _buildCrystalBadge('💚', _userCrystals?.greenCrystals ?? 0, Colors.green[300]!),
                _buildCrystalBadge('⭐', _userCrystals?.goldCrystals ?? 0, Colors.yellow[600]!),
                _buildCrystalBadge('🌈', _userCrystals?.rainbowCrystals ?? 0, Colors.purple[300]!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCrystalBadge(String emoji, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayHabits() {
    dev.log('Building today habits section with ${_todayHabits.length} habits', name: 'HomeScreen');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.blue.withOpacity(0.1), // デバッグ用に背景色を追加
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '今日の習慣',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '習慣数: ${_todayHabits.length}件',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HabitsScreen(),
                    ),
                  ).then((_) => _loadUserData());
                },
                icon: const Icon(Icons.add),
                label: const Text('追加'),
              ),
            ],
          ),
        ),
        if (_todayHabits.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.task_alt, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '習慣を追加して\n冒険を始めよう！',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          // 習慣カードを表示
          ..._todayHabits.map((habit) {
            dev.log('Rendering habit card for: ${habit.title}', name: 'HomeScreen');
            return _buildHabitCard(habit);
          }).toList(),
        ],
      ],
    );
  }

  Widget _buildHabitCard(Habit habit) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: _getDifficultyColor(habit.difficulty).withOpacity(0.2),
          child: Text(
            habit.icon ?? '🎯',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        title: Text(
          habit.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Icon(
                Icons.star,
                size: 14,
                color: _getDifficultyColor(habit.difficulty),
              ),
              const SizedBox(width: 4),
              Text(
                _getDifficultyText(habit.difficulty),
                style: TextStyle(
                  fontSize: 12,
                  color: _getDifficultyColor(habit.difficulty),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '+${_getPointsForDifficulty(habit.difficulty)} pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange[700],
                ),
              ),
              const SizedBox(width: 8),
              const Text('💎+1', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        trailing: ElevatedButton(
          onPressed: () => _completeHabitWithAnimation(habit),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: const Text(
            '完了',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  int _getPointsForDifficulty(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 80;
      case 'normal':
        return 100;
      case 'hard':
        return 150;
      default:
        return 100;
    }
  }

  Future<void> _completeHabitWithAnimation(Habit habit) async {
    await _completeHabit(habit);
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'normal':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getDifficultyText(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 'かんたん';
      case 'normal':
        return 'ふつう';
      case 'hard':
        return 'むずかしい';
      default:
        return '不明';
    }
  }

  Future<void> _completeHabit(Habit habit) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // ポイント計算
      int points = 100;
      if (habit.difficulty == 'easy') {
        points = 80;
      } else if (habit.difficulty == 'hard') {
        points = 150;
      }

      // 習慣ログを記録
      await supabase.from('habit_logs').insert({
        'habit_id': habit.id,
        'user_id': userId,
        'points': points,
        'streak_count': 1,
        'completed_at': DateTime.now().toIso8601String(),
      });

      // 結晶を獲得（直接更新）
      try {
        // 既存の結晶データを取得
        final crystalResponse = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        
        if (crystalResponse != null) {
          // 既存データを更新
          await supabase
              .from('crystals')
              .update({
                'blue_crystals': (crystalResponse['blue_crystals'] ?? 0) + 1,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('user_id', userId);
        } else {
          // 新規作成
          await supabase.from('crystals').insert({
            'user_id': userId,
            'blue_crystals': 1,
            'green_crystals': 0,
            'gold_crystals': 0,
            'rainbow_crystals': 0,
          });
        }
      } catch (e) {
        print('Error updating crystals: $e');
        // 結晶エラーは無視して続行
      }
      
      // ユーザーの経験値とポイントを更新
      int oldLevel = 1;
      int newLevel = 1;
      
      try {
        final userResponse = await supabase
            .from('users')
            .select('experience, level, total_points')
            .eq('id', userId)
            .single();
        
        if (userResponse != null) {
          final currentExp = userResponse['experience'] ?? 0;
          final currentTotalPoints = userResponse['total_points'] ?? 0;
          oldLevel = userResponse['level'] ?? 1;
          final newExp = currentExp + points;
          newLevel = (newExp ~/ 100) + 1;
          
          await supabase
              .from('users')
              .update({
                'experience': newExp,
                'level': newLevel,
                'total_points': currentTotalPoints + points,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', userId);
        }
      } catch (e) {
        print('Error updating user stats: $e');
        // ユーザー統計エラーは無視して続行
      }

      if (mounted) {
        HapticFeedback.mediumImpact();
        
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => _buildCompletionDialog(
            habit: habit,
            points: points,
            newLevel: newLevel,
            oldLevel: oldLevel,
          ),
        );
        
        // データをリロード
        _loadUserData();
      }
    } catch (e) {
      print('Error completing habit: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('エラーが発生しました'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'クイックアクション',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.5,
            children: [
              _buildActionButton(
                icon: Icons.shield,
                label: 'レイドバトル',
                color: Colors.red,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BattleScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.casino,
                label: 'ガチャ',
                color: Colors.purple,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GachaScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.person,
                label: 'キャラクター',
                color: Colors.blue,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CharacterScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.group,
                label: 'ギルド',
                color: Colors.green,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GuildScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionDialog({
    required Habit habit,
    required int points,
    required int newLevel,
    required int oldLevel,
  }) {
    final isLevelUp = newLevel > oldLevel;
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 完了アニメーション
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 500),
              tween: Tween(begin: 0, end: 1),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 60,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            
            // タイトル
            Text(
              '習慣完了！',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
            const SizedBox(height: 8),
            
            // 習慣名
            Text(
              habit.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            
            // 獲得報酬
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text(
                    '獲得報酬',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildRewardItem(
                        icon: '⭐',
                        label: 'ポイント',
                        value: '+$points',
                        color: Colors.orange,
                      ),
                      _buildRewardItem(
                        icon: '💎',
                        label: '青結晶',
                        value: '+1',
                        color: Colors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // レベルアップ表示
            if (isLevelUp) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple[400]!, Colors.purple[600]!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.arrow_upward,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'LEVEL UP! Lv.$oldLevel → Lv.$newLevel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // OKボタン
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  // 画面を更新
                  setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardItem({
    required String icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          icon,
          style: const TextStyle(fontSize: 32),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'HabitRaid',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {},
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadUserData,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusCard(),
                    _buildTodayHabits(),
                    _buildQuickActions(),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue[700],
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
              break; // ホーム（現在の画面）
            case 1:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HabitsScreen()),
              ).then((_) => _loadUserData());
              break;
            case 2:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const BattleScreen()),
              );
              break;
            case 3:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const GachaScreen()),
              );
              break;
            case 4:
              // プロフィール画面（後で実装）
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'ホーム',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.check_circle),
            label: '習慣',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shield),
            label: 'バトル',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.casino),
            label: 'ガチャ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'プロフィール',
          ),
        ],
      ),
    );
  }
}