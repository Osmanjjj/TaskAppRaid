import 'package:health/health.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

// ヘルスケアデータ連携サービス
class HealthIntegrationService {
  static final _supabase = supabase;
  static final HealthFactory _health = HealthFactory();
  
  // 利用可能なヘルスデータタイプ
  static final List<HealthDataType> _healthTypes = [
    HealthDataType.STEPS,
    HealthDataType.DISTANCE_WALKING_RUNNING,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.WORKOUT,
    HealthDataType.HEART_RATE,
    HealthDataType.SLEEP_IN_BED,
    HealthDataType.WATER,
    HealthDataType.MINDFULNESS,
  ];
  
  // ヘルスケアアクセス権限のリクエスト
  static Future<bool> requestHealthPermissions() async {
    try {
      // ヘルスケアへのアクセス権限をリクエスト
      final requested = await _health.requestAuthorization(_healthTypes);
      
      if (!requested) {
        print('ヘルスケアアクセスが拒否されました');
        return false;
      }
      
      // 権限情報を保存
      await _saveHealthPermissionStatus(true);
      
      return true;
    } catch (e) {
      print('ヘルスケア権限リクエストエラー: $e');
      return false;
    }
  }
  
  // 今日の歩数を取得
  static Future<int> getTodaySteps() async {
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      
      // 歩数データを取得
      final steps = await _health.getTotalStepsInInterval(midnight, now);
      
      return steps ?? 0;
    } catch (e) {
      print('歩数取得エラー: $e');
      return 0;
    }
  }
  
  // 今日の運動データを同期
  static Future<Map<String, dynamic>?> syncTodayExerciseData() async {
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      
      // 各種健康データを取得
      final healthData = await _health.getHealthDataFromTypes(
        midnight,
        now,
        _healthTypes,
      );
      
      // データを集計
      int steps = 0;
      double distance = 0;
      double calories = 0;
      int workoutMinutes = 0;
      double waterIntake = 0;
      int mindfulnessMinutes = 0;
      
      for (final data in healthData) {
        switch (data.type) {
          case HealthDataType.STEPS:
            steps += (data.value as num).toInt();
            break;
          case HealthDataType.DISTANCE_WALKING_RUNNING:
            distance += (data.value as num).toDouble();
            break;
          case HealthDataType.ACTIVE_ENERGY_BURNED:
            calories += (data.value as num).toDouble();
            break;
          case HealthDataType.WORKOUT:
            final duration = data.dateTo.difference(data.dateFrom);
            workoutMinutes += duration.inMinutes;
            break;
          case HealthDataType.WATER:
            waterIntake += (data.value as num).toDouble();
            break;
          case HealthDataType.MINDFULNESS:
            final duration = data.dateTo.difference(data.dateFrom);
            mindfulnessMinutes += duration.inMinutes;
            break;
          default:
            break;
        }
      }
      
      // データベースに保存
      final syncedData = {
        'steps': steps,
        'distance_km': distance / 1000, // メートルからキロメートルに変換
        'calories_burned': calories.round(),
        'workout_minutes': workoutMinutes,
        'water_ml': waterIntake.round(),
        'mindfulness_minutes': mindfulnessMinutes,
        'synced_at': DateTime.now().toIso8601String(),
      };
      
      await _saveHealthData(syncedData);
      
      // 習慣の自動完了処理
      await _autoCompleteHabits(syncedData);
      
      // バトルポイント計算
      final battlePoints = _calculateBattlePointsFromHealth(syncedData);
      await _addBattlePoints(battlePoints);
      
      return {
        ...syncedData,
        'battle_points_earned': battlePoints,
      };
    } catch (e) {
      print('運動データ同期エラー: $e');
      return null;
    }
  }
  
  // 睡眠データを取得
  static Future<Map<String, dynamic>?> getSleepData() async {
    try {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      
      // 睡眠データを取得
      final sleepData = await _health.getHealthDataFromTypes(
        yesterday,
        now,
        [HealthDataType.SLEEP_IN_BED],
      );
      
      if (sleepData.isEmpty) return null;
      
      // 睡眠時間を計算
      double totalSleepHours = 0;
      DateTime? bedTime;
      DateTime? wakeTime;
      
      for (final data in sleepData) {
        final duration = data.dateTo.difference(data.dateFrom);
        totalSleepHours += duration.inMinutes / 60;
        
        if (bedTime == null || data.dateFrom.isBefore(bedTime)) {
          bedTime = data.dateFrom;
        }
        if (wakeTime == null || data.dateTo.isAfter(wakeTime)) {
          wakeTime = data.dateTo;
        }
      }
      
      return {
        'sleep_hours': totalSleepHours,
        'bed_time': bedTime?.toIso8601String(),
        'wake_time': wakeTime?.toIso8601String(),
        'sleep_quality': _calculateSleepQuality(totalSleepHours),
      };
    } catch (e) {
      print('睡眠データ取得エラー: $e');
      return null;
    }
  }
  
  // 心拍数データを取得
  static Future<Map<String, dynamic>?> getHeartRateData() async {
    try {
      final now = DateTime.now();
      final oneHourAgo = now.subtract(const Duration(hours: 1));
      
      // 心拍数データを取得
      final heartRateData = await _health.getHealthDataFromTypes(
        oneHourAgo,
        now,
        [HealthDataType.HEART_RATE],
      );
      
      if (heartRateData.isEmpty) return null;
      
      // 平均心拍数を計算
      double totalHeartRate = 0;
      int minHeartRate = 999;
      int maxHeartRate = 0;
      
      for (final data in heartRateData) {
        final rate = (data.value as num).toInt();
        totalHeartRate += rate;
        if (rate < minHeartRate) minHeartRate = rate;
        if (rate > maxHeartRate) maxHeartRate = rate;
      }
      
      final averageHeartRate = totalHeartRate / heartRateData.length;
      
      return {
        'average_heart_rate': averageHeartRate.round(),
        'min_heart_rate': minHeartRate,
        'max_heart_rate': maxHeartRate,
        'measurement_count': heartRateData.length,
      };
    } catch (e) {
      print('心拍数データ取得エラー: $e');
      return null;
    }
  }
  
  // Fitbit連携（WebAPIを使用）
  static Future<bool> connectFitbit(String accessToken) async {
    try {
      // Fitbit APIのアクセストークンを保存
      await _supabase
          .from('user_integrations')
          .upsert({
            'user_id': _supabase.auth.currentUser?.id,
            'integration_type': 'fitbit',
            'access_token': accessToken,
            'is_active': true,
            'connected_at': DateTime.now().toIso8601String(),
          });
      
      // 初回データ同期
      await syncFitbitData(accessToken);
      
      return true;
    } catch (e) {
      print('Fitbit連携エラー: $e');
      return false;
    }
  }
  
  // Fitbitデータを同期
  static Future<Map<String, dynamic>?> syncFitbitData(String accessToken) async {
    try {
      // Fitbit APIからデータを取得（実装例）
      // 実際の実装ではFitbit Web APIを使用
      
      final fitbitData = {
        'steps': 8500,
        'distance': 6.2,
        'floors': 12,
        'calories': 2100,
        'active_minutes': 45,
        'sleep_score': 85,
      };
      
      // データベースに保存
      await _saveHealthData({
        'source': 'fitbit',
        ...fitbitData,
        'synced_at': DateTime.now().toIso8601String(),
      });
      
      // 習慣の自動完了
      await _autoCompleteHabitsFromFitbit(fitbitData);
      
      return fitbitData;
    } catch (e) {
      print('Fitbitデータ同期エラー: $e');
      return null;
    }
  }
  
  // 習慣の自動完了（ヘルスデータに基づく）
  static Future<void> _autoCompleteHabits(Map<String, dynamic> healthData) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // ユーザーの習慣を取得
      final habits = await _supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .eq('is_active', true);
      
      for (final habit in habits) {
        bool shouldComplete = false;
        
        // 習慣のタイプに応じて自動完了を判定
        switch (habit['category']) {
          case 'exercise':
            // 1万歩以上歩いたら「ウォーキング」習慣を完了
            if (habit['title'].contains('ウォーキング') && healthData['steps'] >= 10000) {
              shouldComplete = true;
            }
            // 30分以上運動したら「運動」習慣を完了
            if (habit['title'].contains('運動') && healthData['workout_minutes'] >= 30) {
              shouldComplete = true;
            }
            break;
          case 'health':
            // 2リットル以上水を飲んだら「水分補給」習慣を完了
            if (habit['title'].contains('水') && healthData['water_ml'] >= 2000) {
              shouldComplete = true;
            }
            break;
          case 'mindfulness':
            // 10分以上瞑想したら「瞑想」習慣を完了
            if (habit['title'].contains('瞑想') && healthData['mindfulness_minutes'] >= 10) {
              shouldComplete = true;
            }
            break;
        }
        
        if (shouldComplete) {
          await _completeHabit(habit['id']);
        }
      }
    } catch (e) {
      print('習慣自動完了エラー: $e');
    }
  }
  
  // Fitbitデータから習慣を自動完了
  static Future<void> _autoCompleteHabitsFromFitbit(Map<String, dynamic> fitbitData) async {
    // Fitbit固有のロジック
    await _autoCompleteHabits(fitbitData);
  }
  
  // 習慣を完了
  static Future<void> _completeHabit(String habitId) async {
    try {
      await _supabase.rpc('complete_habit', params: {
        'habit_id': habitId,
        'completed_at': DateTime.now().toIso8601String(),
        'auto_completed': true,
        'source': 'health_integration',
      });
    } catch (e) {
      print('習慣完了エラー: $e');
    }
  }
  
  // ヘルスデータからバトルポイントを計算
  static int _calculateBattlePointsFromHealth(Map<String, dynamic> data) {
    int points = 0;
    
    // 歩数ボーナス
    final steps = data['steps'] ?? 0;
    points += (steps / 100).round(); // 100歩で1ポイント
    if (steps >= 10000) points += 50; // 1万歩ボーナス
    
    // 運動ボーナス
    final workoutMinutes = data['workout_minutes'] ?? 0;
    points += workoutMinutes * 2; // 1分で2ポイント
    
    // カロリーボーナス
    final calories = data['calories_burned'] ?? 0;
    points += (calories / 50).round(); // 50kcalで1ポイント
    
    return points;
  }
  
  // バトルポイントを追加
  static Future<void> _addBattlePoints(int points) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      await _supabase.rpc('add_battle_points', params: {
        'user_id': userId,
        'points': points,
        'source': 'health_integration',
      });
    } catch (e) {
      print('バトルポイント追加エラー: $e');
    }
  }
  
  // 睡眠の質を計算
  static int _calculateSleepQuality(double hours) {
    if (hours >= 7 && hours <= 9) return 100;
    if (hours >= 6 && hours < 7) return 80;
    if (hours >= 5 && hours < 6) return 60;
    return 40;
  }
  
  // ヘルスデータを保存
  static Future<void> _saveHealthData(Map<String, dynamic> data) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      await _supabase
          .from('health_data')
          .upsert({
            'user_id': userId,
            'date': DateTime.now().toIso8601String().split('T')[0],
            ...data,
            'updated_at': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      print('ヘルスデータ保存エラー: $e');
    }
  }
  
  // ヘルスケア権限状態を保存
  static Future<void> _saveHealthPermissionStatus(bool granted) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      await _supabase
          .from('user_settings')
          .upsert({
            'user_id': userId,
            'health_integration_enabled': granted,
            'updated_at': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      print('権限状態保存エラー: $e');
    }
  }
}