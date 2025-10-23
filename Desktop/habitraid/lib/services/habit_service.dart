import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/habit.dart';
import 'notification_service.dart';

class HabitService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Get user's habits
  Future<List<Habit>> getUserHabits({bool activeOnly = true}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      var query = _supabase
          .from('habits')
          .select()
          .eq('user_id', userId);
      
      if (activeOnly) {
        query = query.eq('is_active', true);
      }
      
      final response = await query.order('created_at');
      
      return response.map<Habit>((json) => Habit.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load habits: $e');
    }
  }
  
  // Get habit with streak info
  Future<Map<String, dynamic>> getHabitWithStreak(String habitId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // Get habit (カテゴリーテーブルへのJOINを削除)
      final habitResponse = await _supabase
          .from('habits')
          .select()
          .eq('id', habitId)
          .eq('user_id', userId)
          .single();
      
      // Check if completed today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      final todayLogResponse = await _supabase
          .from('habit_logs')
          .select()
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .gte('completed_at', startOfDay.toIso8601String())
          .lt('completed_at', endOfDay.toIso8601String());
      
      // Get current streak
      final streakResponse = await _supabase
          .from('habit_streaks')
          .select()
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .maybeSingle();
      
      return {
        'habit': Habit.fromJson(habitResponse),
        'completed_today': todayLogResponse.isNotEmpty,
        'current_streak': streakResponse?['current_streak'] ?? 0,
        'longest_streak': streakResponse?['longest_streak'] ?? 0,
      };
    } catch (e) {
      throw Exception('Failed to load habit details: $e');
    }
  }
  
  // Create new habit
  Future<Habit> createHabit({
    required String title,
    String? description,
    required String category,
    required String difficulty,
    required String frequency,
    Map<String, dynamic>? frequencyDetails,
    String? reminderTime,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // For now, just send the frequency type as string
      // TODO: Later update database to support JSONB for more complex frequency settings
      
      final response = await _supabase.from('habits').insert({
        'user_id': userId,
        'title': title,
        'description': description,
        'category': category,
        'difficulty': difficulty,
        'frequency': frequency,  // Send as simple string
        'reminder_time': reminderTime,
        'is_active': true,
        // Store target_days if weekly
        'target_days': frequencyDetails?['days'] ?? [1, 2, 3, 4, 5, 6, 0],
      }).select().single();
      
      final habit = Habit.fromJson(response);
      
      // 通知をスケジュール
      if (reminderTime != null) {
        final timeParts = reminderTime.split(':');
        final now = DateTime.now();
        var scheduledTime = DateTime(
          now.year,
          now.month,
          now.day,
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
        );
        
        // 時刻が過去の場合は翌日にスケジュール
        if (scheduledTime.isBefore(now)) {
          scheduledTime = scheduledTime.add(Duration(days: 1));
        }
        
        await NotificationService.scheduleHabitReminder(
          habit: habit,
          scheduledTime: scheduledTime,
        );
      }
      
      return habit;
    } catch (e) {
      throw Exception('Failed to create habit: $e');
    }
  }
  
  // Update habit
  Future<Habit> updateHabit(
    String habitId, {
    String? title,
    String? description,
    String? category,
    String? difficulty,
    String? frequency,
    Map<String, dynamic>? frequencyDetails,
    String? reminderTime,
    bool? isActive,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      final updates = <String, dynamic>{};
      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (category != null) updates['category'] = category;
      if (difficulty != null) {
        updates['difficulty'] = difficulty;
      }
      if (frequency != null) {
        // For now, just update the frequency type as string
        updates['frequency'] = frequency;
        // Update target_days if provided
        if (frequencyDetails != null && frequencyDetails['days'] != null) {
          updates['target_days'] = frequencyDetails['days'];
        }
      }
      if (reminderTime != null) updates['reminder_time'] = reminderTime;
      if (isActive != null) updates['is_active'] = isActive;
      
      final response = await _supabase
          .from('habits')
          .update(updates)
          .eq('id', habitId)
          .eq('user_id', userId)
          .select()
          .single();
      
      final habit = Habit.fromJson(response);
      
      // 通知を更新
      if (reminderTime != null) {
        // 既存の通知をキャンセル
        await NotificationService.cancelHabitReminder(habitId);
        
        // 新しい通知をスケジュール
        final timeParts = reminderTime.split(':');
        final now = DateTime.now();
        var scheduledTime = DateTime(
          now.year,
          now.month,
          now.day,
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
        );
        
        // 時刻が過去の場合は翌日にスケジュール
        if (scheduledTime.isBefore(now)) {
          scheduledTime = scheduledTime.add(Duration(days: 1));
        }
        
        await NotificationService.scheduleHabitReminder(
          habit: habit,
          scheduledTime: scheduledTime,
        );
      } else if (isActive == false) {
        // 習慣が無効化された場合は通知をキャンセル
        await NotificationService.cancelHabitReminder(habitId);
      }
      
      return habit;
    } catch (e) {
      throw Exception('Failed to update habit: $e');
    }
  }
  
  // Delete habit
  Future<void> deleteHabit(String habitId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // 通知をキャンセル
      await NotificationService.cancelHabitReminder(habitId);
      
      await _supabase
          .from('habits')
          .delete()
          .eq('id', habitId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Failed to delete habit: $e');
    }
  }
  
  // Complete habit
  Future<Map<String, dynamic>> completeHabit(String habitId, {String? note}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // Check if already completed today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      
      final existingLog = await _supabase
          .from('habit_logs')
          .select()
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .gte('completed_at', startOfDay.toIso8601String())
          .lt('completed_at', endOfDay.toIso8601String());
      
      if (existingLog.isNotEmpty) {
        throw Exception('Habit already completed today');
      }
      
      // Get habit details
      final habitResponse = await _supabase
          .from('habits')
          .select()
          .eq('id', habitId)
          .eq('user_id', userId)
          .single();
      
      final difficulty = habitResponse['difficulty'] ?? 'normal';
      
      // Calculate base points
      int points = _calculateBasePoints(difficulty);
      print('Base points for $difficulty: $points');
      
      // Get or create streak
      int currentStreak = 1;
      int longestStreak = 1;
      
      try {
        final streakResponse = await _supabase
            .from('habit_streaks')
            .select()
            .eq('habit_id', habitId)
            .eq('user_id', userId)
            .maybeSingle();
        
        if (streakResponse != null) {
          // Check if completed yesterday
          final yesterday = DateTime.now().subtract(const Duration(days: 1));
          final yesterdayStart = DateTime(yesterday.year, yesterday.month, yesterday.day);
          final yesterdayEnd = yesterdayStart.add(const Duration(days: 1));
          
          final yesterdayLog = await _supabase
              .from('habit_logs')
              .select()
              .eq('habit_id', habitId)
              .eq('user_id', userId)
              .gte('completed_at', yesterdayStart.toIso8601String())
              .lt('completed_at', yesterdayEnd.toIso8601String());
          
          if (yesterdayLog.isNotEmpty) {
            // Continue streak
            currentStreak = (streakResponse['current_streak'] ?? 0) + 1;
            longestStreak = streakResponse['longest_streak'] ?? 1;
            if (currentStreak > longestStreak) {
              longestStreak = currentStreak;
            }
          } else {
            // Reset streak
            currentStreak = 1;
            longestStreak = streakResponse['longest_streak'] ?? 1;
          }
          
          // Update streak
          await _supabase
              .from('habit_streaks')
              .update({
                'current_streak': currentStreak,
                'longest_streak': longestStreak,
                'last_completed_at': DateTime.now().toIso8601String(),
              })
              .eq('habit_id', habitId)
              .eq('user_id', userId);
        } else {
          // Create new streak record
          await _supabase.from('habit_streaks').insert({
            'habit_id': habitId,
            'user_id': userId,
            'current_streak': 1,
            'longest_streak': 1,
            'last_completed_at': DateTime.now().toIso8601String(),
          });
        }
      } catch (e) {
        print('Streak update error: $e');
      }
      
      // Apply streak bonus
      if (currentStreak >= 7) {
        points = (points * 1.5).round();
      } else if (currentStreak >= 3) {
        points = (points * 1.2).round();
      }
      print('Points after streak bonus (streak: $currentStreak): $points');
      
      // Calculate crystals
      int crystals = 1;
      if (currentStreak >= 7) {
        crystals = 2;
      }
      
      // Create habit log
      final logData = {
        'habit_id': habitId,
        'user_id': userId,
        'completed_at': DateTime.now().toIso8601String(),
        'points': points,
        'streak_count': currentStreak,
      };
      
      // Only add notes if provided
      if (note != null && note.isNotEmpty) {
        logData['notes'] = note;
      }
      
      await _supabase.from('habit_logs').insert(logData);
      
      // Update user points and experience
      try {
        final userResponse = await _supabase
            .from('users')
            .select('total_points, experience, level')
            .eq('id', userId)
            .single();
        
        final currentPoints = userResponse['total_points'] ?? 0;
        final currentExp = userResponse['experience'] ?? 0;
        final currentLevel = userResponse['level'] ?? 1;
        
        final newPoints = currentPoints + points;
        final newExp = currentExp + points;
        final newLevel = _calculateLevel(newExp);
        
        await _supabase
            .from('users')
            .update({
              'total_points': newPoints,
              'experience': newExp,
              'level': newLevel,
            })
            .eq('id', userId);
      } catch (e) {
        print('User update error: $e');
      }
      
      final result = {
        'points_earned': points,
        'new_streak': currentStreak,
        'crystals_earned': crystals,
      };
      print('Returning result: $result');
      return result;
    } catch (e) {
      throw Exception('Failed to complete habit: $e');
    }
  }
  
  // Calculate level from experience
  int _calculateLevel(int experience) {
    int level = 1;
    int expNeeded = 100;
    int totalExp = 0;
    
    while (totalExp + expNeeded <= experience) {
      totalExp += expNeeded;
      level++;
      expNeeded = level * level * 100;
    }
    
    return level;
  }
  
  // Get habit logs
  Future<List<HabitLog>> getHabitLogs({
    String? habitId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 30,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      var query = _supabase
          .from('habit_logs')
          .select('*, habit:habits(*)')
          .eq('user_id', userId);
      
      if (habitId != null) {
        query = query.eq('habit_id', habitId);
      }
      
      if (startDate != null) {
        query = query.gte('completed_at', startDate.toIso8601String());
      }
      
      if (endDate != null) {
        query = query.lte('completed_at', endDate.toIso8601String());
      }
      
      final response = await query
          .order('completed_at', ascending: false)
          .limit(limit);
      
      return response.map<HabitLog>((json) => HabitLog.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load habit logs: $e');
    }
  }
  
  // Get today's habits
  Future<List<Map<String, dynamic>>> getTodaysHabits() async {
    try {
      final habits = await getUserHabits();
      final todaysHabits = <Map<String, dynamic>>[];
      
      for (final habit in habits) {
        try {
          final details = await getHabitWithStreak(habit.id);
          
          // Check if habit should be done today based on frequency
          bool shouldDoToday = false;
          
          if (habit.frequency.type == 'daily') {
            shouldDoToday = true;
          } else if (habit.frequency.type == 'weekly' && habit.frequency.days != null) {
            final today = DateTime.now().weekday;
            shouldDoToday = habit.frequency.days!.contains(today);
          }
          
          if (shouldDoToday) {
            todaysHabits.add({
              'habit': habit,
              'completed': details['completed_today'] ?? false,
              'streak': details['current_streak'] ?? 0,
            });
          }
        } catch (e) {
          // Skip this habit if there's an error getting its details
          print('Error getting habit details for ${habit.id}: $e');
        }
      }
      
      return todaysHabits;
    } catch (e) {
      throw Exception('Failed to load today\'s habits: $e');
    }
  }
  
  // Get habit statistics
  Future<Map<String, dynamic>> getHabitStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      startDate ??= DateTime.now().subtract(const Duration(days: 30));
      endDate ??= DateTime.now();
      
      // Get completion stats
      final logs = await getHabitLogs(
        startDate: startDate,
        endDate: endDate,
        limit: 1000,
      );
      
      // Calculate statistics
      int totalCompletions = logs.length;
      int totalPoints = logs.fold(0, (sum, log) => sum + log.points);
      
      // Group by date
      final completionsByDate = <String, int>{};
      for (final log in logs) {
        final dateKey = '${log.completedAt.year}-${log.completedAt.month.toString().padLeft(2, '0')}-${log.completedAt.day.toString().padLeft(2, '0')}';
        completionsByDate[dateKey] = (completionsByDate[dateKey] ?? 0) + 1;
      }
      
      // Calculate completion rate
      final totalDays = endDate.difference(startDate).inDays + 1;
      final daysWithCompletions = completionsByDate.keys.length;
      final completionRate = (daysWithCompletions / totalDays * 100).round();
      
      // Get active streaks
      final streaksResponse = await _supabase
          .from('habit_streaks')
          .select()
          .eq('user_id', userId)
          .gt('current_streak', 0);
      
      final activeStreaks = streaksResponse.length;
      
      return {
        'total_completions': totalCompletions,
        'total_points': totalPoints,
        'completion_rate': completionRate,
        'active_streaks': activeStreaks,
        'completions_by_date': completionsByDate,
      };
    } catch (e) {
      throw Exception('Failed to load statistics: $e');
    }
  }
  
  // Calculate base points based on difficulty
  int _calculateBasePoints(String difficulty) {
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
}