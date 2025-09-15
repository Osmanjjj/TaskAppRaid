import '../models/habit.dart';

class BattlePointService {
  /// バトルポイントを計算する
  /// 要件定義に基づく計算ロジック：
  /// - 基本ポイント: タスク完了時
  /// - ボーナス: 連続達成（×1.5, ×2.0...）
  /// - 難易度補正: Easy×0.8, Normal×1.0, Hard×1.5
  /// - 時間ボーナス: 設定時刻±30分以内で×1.2
  static int calculatePoints({
    required String difficulty,
    required int streakCount,
    required bool isTimeBonus,
    int basePoints = 100,
  }) {
    double points = basePoints.toDouble();
    
    // 難易度補正
    switch (difficulty) {
      case 'easy':
        points *= 0.8;
        break;
      case 'normal':
        points *= 1.0;
        break;
      case 'hard':
        points *= 1.5;
        break;
    }
    
    // ストリークボーナス（連続達成ボーナス）
    if (streakCount > 0) {
      // 7日以上: ×2.0
      // 3-6日: ×1.5
      // 2日: ×1.2
      // 1日: ×1.0
      if (streakCount >= 7) {
        points *= 2.0;
      } else if (streakCount >= 3) {
        points *= 1.5;
      } else if (streakCount >= 2) {
        points *= 1.2;
      }
    }
    
    // 時間ボーナス（設定時刻±30分以内）
    if (isTimeBonus) {
      points *= 1.2;
    }
    
    return points.round();
  }
  
  /// リマインダー時刻との差分をチェックして時間ボーナスが適用されるか判定
  static bool checkTimeBonus(String? reminderTime) {
    if (reminderTime == null) return false;
    
    try {
      // reminder_time形式: "HH:MM:SS"
      final parts = reminderTime.split(':');
      if (parts.length < 2) return false;
      
      final reminderHour = int.parse(parts[0]);
      final reminderMinute = int.parse(parts[1]);
      
      final now = DateTime.now();
      final reminderDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        reminderHour,
        reminderMinute,
      );
      
      // 現在時刻との差分を計算（分単位）
      final difference = now.difference(reminderDateTime).inMinutes.abs();
      
      // ±30分以内なら時間ボーナス
      return difference <= 30;
    } catch (e) {
      print('時間ボーナスチェックエラー: $e');
      return false;
    }
  }
  
  /// 習慣完了時のポイント計算（全ての要素を含む）
  static int calculateHabitCompletionPoints(
    Habit habit,
    int streakCount,
  ) {
    final isTimeBonus = checkTimeBonus(habit.reminderTime);
    
    return calculatePoints(
      difficulty: habit.difficulty,
      streakCount: streakCount,
      isTimeBonus: isTimeBonus,
    );
  }
  
  /// ポイント詳細を取得（UI表示用）
  static Map<String, dynamic> getPointBreakdown({
    required String difficulty,
    required int streakCount,
    required bool isTimeBonus,
    int basePoints = 100,
  }) {
    final breakdown = <String, dynamic>{
      'base': basePoints,
      'difficulty': difficulty,
      'difficultyMultiplier': _getDifficultyMultiplier(difficulty),
      'streakCount': streakCount,
      'streakMultiplier': _getStreakMultiplier(streakCount),
      'hasTimeBonus': isTimeBonus,
      'timeBonusMultiplier': isTimeBonus ? 1.2 : 1.0,
      'total': calculatePoints(
        difficulty: difficulty,
        streakCount: streakCount,
        isTimeBonus: isTimeBonus,
        basePoints: basePoints,
      ),
    };
    
    return breakdown;
  }
  
  static double _getDifficultyMultiplier(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 0.8;
      case 'normal':
        return 1.0;
      case 'hard':
        return 1.5;
      default:
        return 1.0;
    }
  }
  
  static double _getStreakMultiplier(int streakCount) {
    if (streakCount >= 7) {
      return 2.0;
    } else if (streakCount >= 3) {
      return 1.5;
    } else if (streakCount >= 2) {
      return 1.2;
    } else {
      return 1.0;
    }
  }
}