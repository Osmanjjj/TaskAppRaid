import 'package:flutter/material.dart';
import '../../models/habit.dart';
import '../../services/habit_service.dart';
import 'create_habit_screen.dart';
import 'habit_detail_screen.dart';

class HabitsListScreen extends StatefulWidget {
  const HabitsListScreen({super.key});

  @override
  State<HabitsListScreen> createState() => _HabitsListScreenState();
}

class _HabitsListScreenState extends State<HabitsListScreen> {
  final HabitService _habitService = HabitService();
  List<Map<String, dynamic>> _todaysHabits = [];
  bool _isLoading = true;
  String _selectedFilter = 'today'; // 'today', 'all', 'completed'

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    setState(() => _isLoading = true);
    try {
      List<dynamic> habits;
      if (_selectedFilter == 'today') {
        habits = await _habitService.getTodaysHabits();
        _todaysHabits = habits.cast<Map<String, dynamic>>();
      } else {
        final allHabits = await _habitService.getUserHabits(
          activeOnly: _selectedFilter != 'completed',
        );
        _todaysHabits = [];
        for (final habit in allHabits) {
          final details = await _habitService.getHabitWithStreak(habit.id);
          _todaysHabits.add({
            'habit': habit,
            'completed': details['completed_today'] ?? false,
            'streak': details['current_streak'] ?? 0,
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('習慣の読み込みに失敗しました: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _completeHabit(String habitId) async {
    try {
      final result = await _habitService.completeHabit(habitId);
      
      // デバッグ用ログ
      print('Complete habit result: $result');
      print('Points earned: ${result['points_earned']}');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '習慣を完了しました！ +${result['points_earned']}pts',
            ),
            backgroundColor: Colors.green,
            action: result['crystals_earned'] > 0
                ? SnackBarAction(
                    label: '+${result['crystals_earned']} クリスタル',
                    textColor: Colors.yellow,
                    onPressed: () {},
                  )
                : null,
          ),
        );
      }
      
      if (mounted) {
        await _loadHabits();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('習慣の完了に失敗しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'normal':
        return Colors.blue;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  int _getBasePoints(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 8;
      case 'normal':
        return 10;
      case 'hard':
        return 15;
      default:
        return 10;
    }
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'health':
        return Icons.favorite;
      case 'fitness':
        return Icons.fitness_center;
      case 'learning':
        return Icons.school;
      case 'work':
        return Icons.work;
      case 'mindfulness':
        return Icons.self_improvement;
      default:
        return Icons.check_circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('習慣クエスト'),
        backgroundColor: Colors.purple.shade700,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() => _selectedFilter = value);
              _loadHabits();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'today',
                child: Text('今日の習慣'),
              ),
              const PopupMenuItem(
                value: 'all',
                child: Text('すべての習慣'),
              ),
              const PopupMenuItem(
                value: 'completed',
                child: Text('完了済み'),
              ),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.purple.shade50,
              Colors.blue.shade50,
            ],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _todaysHabits.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.event_busy,
                          size: 80,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '習慣がありません',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '新しい習慣を追加して冒険を始めましょう！',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadHabits,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _todaysHabits.length,
                      itemBuilder: (context, index) {
                        final habitData = _todaysHabits[index];
                        final habit = habitData['habit'] as Habit;
                        final completed = habitData['completed'] as bool;
                        final streak = habitData['streak'] as int;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: completed ? 1 : 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: completed
                                ? BorderSide(
                                    color: Colors.green.shade300,
                                    width: 2,
                                  )
                                : BorderSide.none,
                          ),
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => HabitDetailScreen(
                                    habitId: habit.id,
                                  ),
                                ),
                              ).then((_) => _loadHabits());
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  // Icon
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: completed
                                          ? Colors.green.shade100
                                          : _getDifficultyColor(habit.difficulty)
                                              .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      _getCategoryIcon(habit.category),
                                      color: completed
                                          ? Colors.green
                                          : _getDifficultyColor(habit.difficulty),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  
                                  // Content
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          habit.title,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            decoration: completed
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: completed
                                                ? Colors.grey.shade600
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            // Difficulty badge
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _getDifficultyColor(
                                                  habit.difficulty,
                                                ).withOpacity(0.2),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                habit.difficulty == 'easy'
                                                    ? '簡単'
                                                    : habit.difficulty == 'normal'
                                                        ? '普通'
                                                        : '困難',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: _getDifficultyColor(
                                                    habit.difficulty,
                                                  ),
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            
                                            // Points display
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.amber.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.star,
                                                    size: 14,
                                                    color: Colors.amber.shade700,
                                                  ),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    '${_getBasePoints(habit.difficulty)}pts',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.amber.shade700,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            
                                            // Streak
                                            if (streak > 0) ...[
                                              Icon(
                                                Icons.local_fire_department,
                                                size: 16,
                                                color: Colors.orange,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                '$streak日',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.orange.shade700,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  // Action button
                                  if (!completed)
                                    IconButton(
                                      onPressed: () => _completeHabit(habit.id),
                                      icon: const Icon(Icons.check_circle_outline),
                                      iconSize: 32,
                                      color: Colors.purple,
                                    )
                                  else
                                    Icon(
                                      Icons.check_circle,
                                      size: 32,
                                      color: Colors.green,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateHabitScreen()),
          ).then((_) => _loadHabits());
        },
        backgroundColor: Colors.purple,
        icon: const Icon(Icons.add),
        label: const Text('新しい習慣'),
      ),
    );
  }
}