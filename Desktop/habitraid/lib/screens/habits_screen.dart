import 'package:flutter/material.dart';
import '../main.dart';
import '../models/habit.dart';
import 'add_habit_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  List<Habit> _habits = [];
  Map<String, dynamic> _userStats = {};
  bool _isLoading = true;
  Set<String> _completedHabitIds = {};  // 今日完了した習慣のIDを記録

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadCompletedHabits() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // 今日の開始時刻を取得（00:00:00）
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      // 今日完了した習慣のログを取得
      final logs = await supabase
          .from('habit_logs')
          .select('habit_id')
          .eq('user_id', userId)
          .gte('completed_at', todayStart.toIso8601String());
      
      if (logs != null && logs is List) {
        setState(() {
          _completedHabitIds = logs.map<String>((log) => log['habit_id'] as String).toSet();
        });
        print('今日完了した習慣: ${_completedHabitIds.length}件');
      }
    } catch (e) {
      print('完了習慣の読み込みエラー: $e');
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // 完了済み習慣も同時に読み込む
    await _loadCompletedHabits();
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // 習慣を取得
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      if (habitsResponse != null) {
        _habits = (habitsResponse as List)
            .map((e) => Habit.fromJson(e))
            .toList();
      }

      // 統計を取得（直接クエリ）
      try {
        // ユーザー情報を取得
        final userResponse = await supabase
            .from('users')
            .select('level, experience, total_points')
            .eq('id', userId)
            .single();
        
        // 習慣数を取得
        final habitsCount = await supabase
            .from('habits')
            .select('id')
            .eq('user_id', userId)
            .eq('is_active', true);
        
        // 今日完了した習慣数を取得
        final today = DateTime.now();
        final todayStart = DateTime(today.year, today.month, today.day).toIso8601String();
        final todayEnd = DateTime(today.year, today.month, today.day, 23, 59, 59).toIso8601String();
        
        final completedToday = await supabase
            .from('habit_logs')
            .select('habit_id')
            .eq('user_id', userId)
            .gte('completed_at', todayStart)
            .lte('completed_at', todayEnd);
        
        // 最大ストリークを取得
        final streakResponse = await supabase
            .from('habit_logs')
            .select('streak_count')
            .eq('user_id', userId)
            .order('streak_count', ascending: false)
            .limit(1);
        
        _userStats = {
          'total_habits': (habitsCount as List?)?.length ?? 0,
          'completed_today': (completedToday as List?)?.toSet().length ?? 0,
          'current_streak': streakResponse != null && (streakResponse as List).isNotEmpty 
              ? streakResponse[0]['streak_count'] ?? 0 
              : 0,
          'total_points': userResponse?['total_points'] ?? 0,
          'level': userResponse?['level'] ?? 1,
          'experience': userResponse?['experience'] ?? 0,
        };
      } catch (e) {
        print('Error loading stats: $e');
        _userStats = {
          'total_habits': 0,
          'completed_today': 0,
          'current_streak': 0,
          'total_points': 0,
          'level': 1,
          'experience': 0,
        };
      }
    } catch (e) {
      print('Error loading data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleHabitStatus(Habit habit) async {
    try {
      await supabase
          .from('habits')
          .update({'is_active': !habit.isActive})
          .eq('id', habit.id);
      
      _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              habit.isActive ? '習慣を無効にしました' : '習慣を有効にしました',
            ),
          ),
        );
      }
    } catch (e) {
      print('Error toggling habit: $e');
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('習慣を削除'),
        content: Text('「${habit.title}」を削除してもよろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase
            .from('habits')
            .delete()
            .eq('id', habit.id);
        
        _loadData();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('習慣を削除しました'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        print('Error deleting habit: $e');
      }
    }
  }

  Widget _buildStatsCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              '習慣統計',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  '総習慣数',
                  '${_userStats['total_habits'] ?? 0}',
                  Icons.list,
                  Colors.blue,
                ),
                _buildStatItem(
                  '今日完了',
                  '${_userStats['completed_today'] ?? 0}',
                  Icons.check_circle,
                  Colors.green,
                ),
                _buildStatItem(
                  '連続日数',
                  '${_userStats['current_streak'] ?? 0}',
                  Icons.local_fire_department,
                  Colors.orange,
                ),
                _buildStatItem(
                  '総ポイント',
                  '${_userStats['total_points'] ?? 0}',
                  Icons.star,
                  Colors.yellow[700]!,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildHabitCard(Habit habit) {
    final isCompleted = _completedHabitIds.contains(habit.id);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundColor: habit.color != null
                  ? Color(int.parse(habit.color!.substring(1), radix: 16) + 0xFF000000)
                  : Colors.grey,
              child: Text(
                habit.icon ?? '📝',
                style: const TextStyle(fontSize: 20),
              ),
            ),
            if (isCompleted)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                habit.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: habit.isActive ? null : TextDecoration.lineThrough,
                  color: habit.isActive ? null : Colors.grey,
                ),
              ),
            ),
            if (isCompleted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '完了済',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (habit.description?.isNotEmpty == true)
              Text(habit.description!),
            Row(
              children: [
                Chip(
                  label: Text(
                    _getDifficultyText(habit.difficulty),
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: _getDifficultyColor(habit.difficulty).withOpacity(0.2),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                const SizedBox(width: 8),
                Text(
                  _getFrequencyText(habit.frequency.toJson()),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'toggle':
                _toggleHabitStatus(habit);
                break;
              case 'delete':
                _deleteHabit(habit);
                break;
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'toggle',
              child: Row(
                children: [
                  Icon(
                    habit.isActive ? Icons.pause : Icons.play_arrow,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(habit.isActive ? '無効にする' : '有効にする'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 20, color: Colors.red),
                  SizedBox(width: 8),
                  Text('削除', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
        return difficulty;
    }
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

  String _getFrequencyText(Map<String, dynamic> frequency) {
    final type = frequency['type'] ?? 'daily';
    switch (type) {
      case 'daily':
        return '毎日';
      case 'weekly':
        final days = frequency['days'] as List?;
        return '週${days?.length ?? 0}回';
      case 'custom':
        return 'カスタム';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '習慣管理',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                children: [
                  _buildStatsCard(),
                  if (_habits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.inbox,
                              size: 80,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text(
                              '習慣がありません',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              '右下の＋ボタンから追加してください',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._habits.map((habit) => _buildHabitCard(habit)).toList(),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddHabitScreen(),
            ),
          );
          if (result == true) {
            _loadData();
          }
        },
        backgroundColor: Colors.green[700],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}