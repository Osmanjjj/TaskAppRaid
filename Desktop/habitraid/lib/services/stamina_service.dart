import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'dart:async';

/// ⚡ 習慣チェインシステム - スタミナサービス
/// 要件定義に基づく革新的なスタミナメカニズム
class StaminaService {
  static final _supabase = supabase;
  static Timer? _recoveryTimer;
  static const int maxFreeStamina = 100;
  static const int maxPremiumStamina = 500; // 課金で上限UP
  static const int recoveryInterval = 5; // 5分ごとに回復
  static const int recoveryAmount = 1;
  static const int bonusMultiplier = 2; // 翌日ボーナス倍率
  
  /// スタミナ情報を取得
  static Future<Map<String, dynamic>> getStaminaInfo() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final response = await _supabase
          .from('user_stamina')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      if (response == null) {
        // 初回作成
        await _createInitialStamina(userId);
        return await getStaminaInfo();
      }
      
      // 自動回復を計算
      final lastRecovery = DateTime.parse(response['last_recovery']);
      final now = DateTime.now();
      final minutesPassed = now.difference(lastRecovery).inMinutes;
      final recoveryCount = minutesPassed ~/ recoveryInterval;
      
      if (recoveryCount > 0) {
        await _applyAutoRecovery(userId, response, recoveryCount);
        return await getStaminaInfo();
      }
      
      return {
        'current': response['current_stamina'] ?? 0,
        'max': response['max_stamina'] ?? maxFreeStamina,
        'bonus': response['bonus_stamina'] ?? 0,
        'nextRecovery': _calculateNextRecovery(lastRecovery),
        'isPremium': response['is_premium'] ?? false,
        'conversionRate': response['conversion_rate'] ?? 1.0,
        'unusedYesterday': response['unused_yesterday'] ?? 0,
      };
    } catch (e) {
      print('スタミナ情報取得エラー: $e');
      return _getDefaultStaminaInfo();
    }
  }
  
  /// 習慣達成時のスタミナ生成
  static Future<Map<String, dynamic>> generateStaminaFromHabit({
    required String habitId,
    required String difficulty,
    required int streakCount,
    bool perfectTiming = false,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // 基本スタミナ生成量を計算
      int baseGeneration = 10;
      double multiplier = 1.0;
      
      // 難易度によるボーナス
      switch (difficulty) {
        case 'easy':
          baseGeneration = 5;
          break;
        case 'normal':
          baseGeneration = 10;
          break;
        case 'hard':
          baseGeneration = 20;
          break;
      }
      
      // 連続達成ボーナス
      if (streakCount >= 30) {
        multiplier *= 3.0; // 30日連続で3倍
      } else if (streakCount >= 7) {
        multiplier *= 2.0; // 7日連続で2倍
      } else if (streakCount >= 3) {
        multiplier *= 1.5; // 3日連続で1.5倍
      }
      
      // パーフェクトタイミングボーナス
      if (perfectTiming) {
        multiplier *= 1.5;
      }
      
      // 課金による変換率UP
      final staminaInfo = await getStaminaInfo();
      final conversionRate = staminaInfo['conversionRate'] ?? 1.0;
      multiplier *= conversionRate;
      
      final generatedStamina = (baseGeneration * multiplier).round();
      
      // スタミナを追加
      await _addStamina(userId, generatedStamina, 'habit_completion');
      
      // 習慣完了ログを記録
      await _logStaminaGeneration(
        userId: userId,
        habitId: habitId,
        amount: generatedStamina,
        reason: 'habit_completion',
        metadata: {
          'difficulty': difficulty,
          'streak': streakCount,
          'perfectTiming': perfectTiming,
          'multiplier': multiplier,
        },
      );
      
      return {
        'generated': generatedStamina,
        'difficulty': difficulty,
        'streak': streakCount,
        'multiplier': multiplier,
        'message': _getGenerationMessage(generatedStamina, streakCount),
      };
    } catch (e) {
      print('スタミナ生成エラー: $e');
      throw e;
    }
  }
  
  /// 特殊スキル使用
  static Future<bool> useSpecialSkill({
    required String skillId,
    required int cost,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final staminaInfo = await getStaminaInfo();
      final currentStamina = staminaInfo['current'] ?? 0;
      
      if (currentStamina < cost) {
        throw Exception('スタミナが不足しています');
      }
      
      // スタミナを消費
      await _consumeStamina(userId, cost, 'skill_use');
      
      // スキル使用ログを記録
      await _supabase.from('skill_usage_logs').insert({
        'user_id': userId,
        'skill_id': skillId,
        'stamina_cost': cost,
        'metadata': metadata,
        'used_at': DateTime.now().toIso8601String(),
      });
      
      return true;
    } catch (e) {
      print('スキル使用エラー: $e');
      return false;
    }
  }
  
  /// 翌日ボーナス処理
  static Future<Map<String, dynamic>> processDailyBonus() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final response = await _supabase
          .from('user_stamina')
          .select()
          .eq('user_id', userId)
          .single();
      
      final currentStamina = response['current_stamina'] ?? 0;
      final lastBonus = response['last_bonus_date'] != null
          ? DateTime.parse(response['last_bonus_date'])
          : null;
      
      // 今日すでにボーナスを受け取っているかチェック
      final today = DateTime.now();
      if (lastBonus != null && 
          lastBonus.year == today.year &&
          lastBonus.month == today.month &&
          lastBonus.day == today.day) {
        return {
          'success': false,
          'message': '本日のボーナスは既に受け取っています',
        };
      }
      
      // 未使用スタミナをボーナスに変換
      int bonusAmount = 0;
      if (currentStamina > 50) {
        bonusAmount = ((currentStamina - 50) * bonusMultiplier).round();
      }
      
      // ボーナススタミナを付与
      await _supabase.from('user_stamina').update({
        'bonus_stamina': bonusAmount,
        'unused_yesterday': currentStamina,
        'last_bonus_date': today.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId);
      
      return {
        'success': true,
        'bonusAmount': bonusAmount,
        'unusedStamina': currentStamina,
        'message': bonusAmount > 0 
            ? '未使用スタミナ${currentStamina}が翌日ボーナス${bonusAmount}に変換されました！'
            : 'スタミナを50以上残すと翌日ボーナスが獲得できます',
      };
    } catch (e) {
      print('翌日ボーナス処理エラー: $e');
      throw e;
    }
  }
  
  /// スタミナ上限をアップグレード（課金機能）
  static Future<bool> upgradeStaminaLimit() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      await _supabase.from('user_stamina').update({
        'max_stamina': maxPremiumStamina,
        'is_premium': true,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('スタミナ上限アップグレードエラー: $e');
      return false;
    }
  }
  
  /// スタミナ変換効率をアップグレード（課金機能）
  static Future<bool> upgradeConversionRate({double newRate = 1.5}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      await _supabase.from('user_stamina').update({
        'conversion_rate': newRate,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('変換率アップグレードエラー: $e');
      return false;
    }
  }
  
  // === プライベートメソッド ===
  
  static Future<void> _createInitialStamina(String userId) async {
    await _supabase.from('user_stamina').insert({
      'user_id': userId,
      'current_stamina': maxFreeStamina,
      'max_stamina': maxFreeStamina,
      'bonus_stamina': 0,
      'is_premium': false,
      'conversion_rate': 1.0,
      'last_recovery': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static Future<void> _applyAutoRecovery(
    String userId,
    Map<String, dynamic> currentData,
    int recoveryCount,
  ) async {
    final currentStamina = currentData['current_stamina'] ?? 0;
    final maxStamina = currentData['max_stamina'] ?? maxFreeStamina;
    final recoveredStamina = (currentStamina + (recoveryCount * recoveryAmount))
        .clamp(0, maxStamina);
    
    await _supabase.from('user_stamina').update({
      'current_stamina': recoveredStamina,
      'last_recovery': DateTime.now().toIso8601String(),
    }).eq('user_id', userId);
  }
  
  static Future<void> _addStamina(String userId, int amount, String reason) async {
    final current = await getStaminaInfo();
    final currentStamina = current['current'] ?? 0;
    final maxStamina = current['max'] ?? maxFreeStamina;
    final bonusStamina = current['bonus'] ?? 0;
    
    // ボーナススタミナは上限を超えて追加可能
    int newStamina = currentStamina + amount;
    int newBonus = bonusStamina;
    
    if (newStamina > maxStamina) {
      newBonus += (newStamina - maxStamina);
      newStamina = maxStamina;
    }
    
    await _supabase.from('user_stamina').update({
      'current_stamina': newStamina,
      'bonus_stamina': newBonus,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', userId);
  }
  
  static Future<void> _consumeStamina(String userId, int amount, String reason) async {
    final current = await getStaminaInfo();
    final currentStamina = current['current'] ?? 0;
    final bonusStamina = current['bonus'] ?? 0;
    
    int remainingCost = amount;
    int newBonus = bonusStamina;
    int newStamina = currentStamina;
    
    // まずボーナススタミナから消費
    if (bonusStamina > 0) {
      if (bonusStamina >= remainingCost) {
        newBonus -= remainingCost;
        remainingCost = 0;
      } else {
        remainingCost -= bonusStamina;
        newBonus = 0;
      }
    }
    
    // 残りを通常スタミナから消費
    if (remainingCost > 0) {
      newStamina = (currentStamina - remainingCost).clamp(0, currentStamina);
    }
    
    await _supabase.from('user_stamina').update({
      'current_stamina': newStamina,
      'bonus_stamina': newBonus,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', userId);
  }
  
  static Future<void> _logStaminaGeneration({
    required String userId,
    required String habitId,
    required int amount,
    required String reason,
    Map<String, dynamic>? metadata,
  }) async {
    await _supabase.from('stamina_logs').insert({
      'user_id': userId,
      'habit_id': habitId,
      'amount': amount,
      'reason': reason,
      'metadata': metadata,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static DateTime _calculateNextRecovery(DateTime lastRecovery) {
    final now = DateTime.now();
    final minutesSinceRecovery = now.difference(lastRecovery).inMinutes;
    final minutesToNext = recoveryInterval - (minutesSinceRecovery % recoveryInterval);
    return now.add(Duration(minutes: minutesToNext));
  }
  
  static String _getGenerationMessage(int amount, int streak) {
    if (streak >= 30) {
      return '🔥 30日連続達成！スタミナ+$amount (3倍ボーナス!)';
    } else if (streak >= 7) {
      return '⚡ 7日連続達成！スタミナ+$amount (2倍ボーナス!)';
    } else if (streak >= 3) {
      return '✨ 3日連続！スタミナ+$amount (1.5倍ボーナス!)';
    } else {
      return '💪 タスク完了！スタミナ+$amount';
    }
  }
  
  static Map<String, dynamic> _getDefaultStaminaInfo() {
    return {
      'current': 0,
      'max': maxFreeStamina,
      'bonus': 0,
      'nextRecovery': DateTime.now().add(Duration(minutes: recoveryInterval)),
      'isPremium': false,
      'conversionRate': 1.0,
      'unusedYesterday': 0,
    };
  }
  
  /// 自動回復タイマーを開始
  static void startAutoRecoveryTimer() {
    _recoveryTimer?.cancel();
    _recoveryTimer = Timer.periodic(
      Duration(minutes: recoveryInterval),
      (timer) async {
        try {
          await getStaminaInfo(); // 自動回復を適用
        } catch (e) {
          print('自動回復エラー: $e');
        }
      },
    );
  }
  
  /// タイマーを停止
  static void stopAutoRecoveryTimer() {
    _recoveryTimer?.cancel();
    _recoveryTimer = null;
  }
}