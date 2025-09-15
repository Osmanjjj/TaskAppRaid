import '../main.dart';

/// ストリーク（連続達成）管理サービス
class StreakService {
  /// 習慣のストリーク情報を取得
  static Future<int> getHabitStreak(String habitId, String userId) async {
    try {
      // 習慣の完了ログを取得（日付降順）
      final logs = await supabase
          .from('habit_logs')
          .select('completed_at')
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .order('completed_at', ascending: false);

      if (logs == null || logs.isEmpty) {
        return 0;
      }

      // 連続達成日数を計算
      int streak = 0;
      DateTime? lastDate;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final log in logs) {
        final completedAt = DateTime.parse(log['completed_at']);
        final completedDate = DateTime(
          completedAt.year,
          completedAt.month,
          completedAt.day,
        );

        if (lastDate == null) {
          // 最初のログ
          // 今日または昨日の場合のみストリーク開始
          final daysDiff = today.difference(completedDate).inDays;
          if (daysDiff <= 1) {
            streak = 1;
            lastDate = completedDate;
          } else {
            break; // ストリークが切れている
          }
        } else {
          // 前のログと比較
          final daysDiff = lastDate.difference(completedDate).inDays;
          if (daysDiff == 1) {
            // 連続している
            streak++;
            lastDate = completedDate;
          } else {
            break; // ストリークが切れた
          }
        }
      }

      return streak;
    } catch (e) {
      print('ストリーク取得エラー: $e');
      return 0;
    }
  }

  /// 全習慣の最大ストリークを取得
  static Future<int> getMaxStreak(String userId) async {
    try {
      final habits = await supabase
          .from('habits')
          .select('id')
          .eq('user_id', userId);

      if (habits == null || habits.isEmpty) {
        return 0;
      }

      int maxStreak = 0;
      for (final habit in habits) {
        final streak = await getHabitStreak(habit['id'], userId);
        if (streak > maxStreak) {
          maxStreak = streak;
        }
      }

      return maxStreak;
    } catch (e) {
      print('最大ストリーク取得エラー: $e');
      return 0;
    }
  }

  /// ストリークボーナスの倍率を計算
  static double getStreakMultiplier(int streak) {
    if (streak < 3) return 1.0;      // 3日未満: ボーナスなし
    if (streak < 7) return 1.2;      // 3-6日: 1.2倍
    if (streak < 14) return 1.5;     // 7-13日: 1.5倍
    if (streak < 30) return 1.8;     // 14-29日: 1.8倍
    if (streak < 60) return 2.0;     // 30-59日: 2.0倍
    if (streak < 100) return 2.5;    // 60-99日: 2.5倍
    return 3.0;                       // 100日以上: 3.0倍
  }

  /// ストリークに応じた追加報酬を取得
  static Map<String, int> getStreakRewards(int streak) {
    final rewards = <String, int>{};

    // マイルストーン報酬
    switch (streak) {
      case 3:
        rewards['green_crystals'] = 1;
        break;
      case 7:
        rewards['green_crystals'] = 5;
        break;
      case 14:
        rewards['gold_crystals'] = 1;
        break;
      case 30:
        rewards['gold_crystals'] = 5;
        rewards['green_crystals'] = 10;
        break;
      case 60:
        rewards['rainbow_crystals'] = 1;
        rewards['gold_crystals'] = 10;
        break;
      case 100:
        rewards['rainbow_crystals'] = 5;
        rewards['gold_crystals'] = 20;
        break;
      case 365:
        rewards['rainbow_crystals'] = 50;
        break;
    }

    return rewards;
  }

  /// 今日すでに完了しているかチェック
  static Future<bool> isCompletedToday(String habitId, String userId) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      final logs = await supabase
          .from('habit_logs')
          .select('id')
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .gte('completed_at', todayStart.toIso8601String())
          .lt('completed_at', todayEnd.toIso8601String());

      return logs != null && logs.isNotEmpty;
    } catch (e) {
      print('完了チェックエラー: $e');
      return false;
    }
  }

  /// 習慣完了時のストリーク更新
  static Future<Map<String, dynamic>> completeHabitWithStreak({
    required String habitId,
    required String userId,
    required int basePoints,
  }) async {
    try {
      // すでに今日完了しているかチェック
      if (await isCompletedToday(habitId, userId)) {
        return {
          'success': false,
          'message': 'この習慣は今日すでに完了しています',
        };
      }

      // 現在のストリークを取得
      final currentStreak = await getHabitStreak(habitId, userId);
      final newStreak = currentStreak + 1;

      // ストリークボーナスを計算
      final multiplier = getStreakMultiplier(newStreak);
      final totalPoints = (basePoints * multiplier).round();

      // ストリーク報酬を取得
      final rewards = getStreakRewards(newStreak);

      // 習慣ログを記録
      await supabase.from('habit_logs').insert({
        'habit_id': habitId,
        'user_id': userId,
        'points': totalPoints,
        'streak_count': newStreak,
        'completed_at': DateTime.now().toIso8601String(),
      });

      // 結晶報酬がある場合は付与
      if (rewards.isNotEmpty) {
        final crystalData = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();

        if (crystalData != null) {
          await supabase.from('crystals').update({
            'blue_crystals': (crystalData['blue_crystals'] ?? 0) + 
                             (rewards['blue_crystals'] ?? 0),
            'green_crystals': (crystalData['green_crystals'] ?? 0) + 
                              (rewards['green_crystals'] ?? 0),
            'gold_crystals': (crystalData['gold_crystals'] ?? 0) + 
                             (rewards['gold_crystals'] ?? 0),
            'rainbow_crystals': (crystalData['rainbow_crystals'] ?? 0) + 
                                (rewards['rainbow_crystals'] ?? 0),
            'updated_at': DateTime.now().toIso8601String(),
          }).eq('user_id', userId);
        }
      }

      return {
        'success': true,
        'streak': newStreak,
        'multiplier': multiplier,
        'points': totalPoints,
        'basePoints': basePoints,
        'rewards': rewards,
      };
    } catch (e) {
      print('ストリーク更新エラー: $e');
      return {
        'success': false,
        'message': 'エラーが発生しました: $e',
      };
    }
  }
}