import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/crystal.dart';

/// 要件定義に基づく結晶の種類
enum CrystalType {
  blue('blue', '青結晶', 1),      // 単発タスク（1個）
  green('green', '緑結晶', 5),    // 7日連続（5個）
  gold('gold', '金結晶', 20),     // 30日連続（20個）
  rainbow('rainbow', '虹結晶', 3); // 仲間支援（3個）
  
  final String id;
  final String displayName;
  final int amount;
  
  const CrystalType(this.id, this.displayName, this.amount);
}

class CrystalServiceV2 {
  static final _supabase = Supabase.instance.client;
  
  /// タスク完了時の結晶獲得
  static Future<Map<String, dynamic>> awardCrystalsForTask({
    required String userId,
    required int streakCount,
    bool isSupportReward = false,
  }) async {
    try {
      CrystalType crystalType;
      String reason;
      
      if (isSupportReward) {
        // 仲間からの応援
        crystalType = CrystalType.rainbow;
        reason = '仲間からの応援';
      } else if (streakCount >= 30) {
        // 30日連続達成
        crystalType = CrystalType.gold;
        reason = '30日連続達成！';
      } else if (streakCount >= 7) {
        // 7日連続達成
        crystalType = CrystalType.green;
        reason = '7日連続達成！';
      } else {
        // 単発タスク完了
        crystalType = CrystalType.blue;
        reason = 'タスク完了';
      }
      
      // 結晶を付与
      await _addCrystals(
        userId: userId,
        crystalType: crystalType.id,
        amount: crystalType.amount,
        reason: reason,
      );
      
      return {
        'type': crystalType.id,
        'displayName': crystalType.displayName,
        'amount': crystalType.amount,
        'reason': reason,
      };
    } catch (e) {
      print('結晶付与エラー: $e');
      throw e;
    }
  }
  
  /// 結晶をインベントリに追加
  static Future<void> _addCrystals({
    required String userId,
    required String crystalType,
    required int amount,
    required String reason,
  }) async {
    // crystal_inventory テーブルに追加または更新
    final existingInventory = await _supabase
        .from('crystal_inventory')
        .select()
        .eq('user_id', userId)
        .eq('crystal_type', crystalType)
        .maybeSingle();
    
    if (existingInventory != null) {
      // 既存のインベントリを更新
      await _supabase
          .from('crystal_inventory')
          .update({
            'quantity': existingInventory['quantity'] + amount,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', existingInventory['id']);
    } else {
      // 新規インベントリを作成
      await _supabase
          .from('crystal_inventory')
          .insert({
            'user_id': userId,
            'crystal_type': crystalType,
            'quantity': amount,
          });
    }
    
    // crystal_logs に記録
    await _supabase
        .from('crystal_logs')
        .insert({
          'user_id': userId,
          'crystal_type': crystalType,
          'amount': amount,
          'action': 'earned',
          'reason': reason,
        });
  }
  
  /// ユーザーの結晶残高を取得
  static Future<Map<String, int>> getUserCrystalBalance(String userId) async {
    try {
      final inventory = await _supabase
          .from('crystal_inventory')
          .select()
          .eq('user_id', userId);
      
      final balance = <String, int>{};
      
      // デフォルト値を設定
      for (final type in CrystalType.values) {
        balance[type.id] = 0;
      }
      
      // 実際の残高を反映
      if (inventory != null && inventory is List) {
        for (final item in inventory) {
          balance[item['crystal_type']] = item['quantity'] ?? 0;
        }
      }
      
      return balance;
    } catch (e) {
      print('結晶残高取得エラー: $e');
      return {
        'blue': 0,
        'green': 0,
        'gold': 0,
        'rainbow': 0,
      };
    }
  }
  
  /// 結晶の合計値を取得（ガチャ用）
  static Future<int> getTotalCrystalValue(String userId) async {
    final balance = await getUserCrystalBalance(userId);
    
    // 各結晶の価値を計算（青結晶を基準1として）
    // 青: 1, 緑: 5, 金: 20, 虹: 3
    int total = 0;
    total += balance['blue'] ?? 0;
    total += (balance['green'] ?? 0) * 5;
    total += (balance['gold'] ?? 0) * 20;
    total += (balance['rainbow'] ?? 0) * 3;
    
    return total;
  }
  
  /// ガチャを実行（結晶を消費）
  static Future<bool> consumeCrystalsForGacha({
    required String userId,
    required int cost, // 単発: 5, 10連: 45
    required String gachaType,
  }) async {
    try {
      final totalValue = await getTotalCrystalValue(userId);
      
      if (totalValue < cost) {
        return false; // 結晶不足
      }
      
      final balance = await getUserCrystalBalance(userId);
      int remaining = cost;
      
      // 消費優先順位: 青 > 虹 > 緑 > 金
      final consumptionOrder = [
        {'type': 'blue', 'value': 1},
        {'type': 'rainbow', 'value': 3},
        {'type': 'green', 'value': 5},
        {'type': 'gold', 'value': 20},
      ];
      
      final consumption = <String, int>{};
      
      for (final crystal in consumptionOrder) {
        final type = crystal['type'] as String;
        final value = crystal['value'] as int;
        final available = balance[type] ?? 0;
        
        if (available > 0 && remaining > 0) {
          final needed = (remaining / value).ceil();
          final consume = needed > available ? available : needed;
          
          consumption[type] = consume;
          remaining -= consume * value;
        }
      }
      
      // 結晶を消費
      for (final entry in consumption.entries) {
        await _consumeCrystals(
          userId: userId,
          crystalType: entry.key,
          amount: entry.value,
          reason: gachaType == 'single' ? '単発ガチャ' : '10連ガチャ',
        );
      }
      
      return true;
    } catch (e) {
      print('結晶消費エラー: $e');
      return false;
    }
  }
  
  /// 結晶を消費
  static Future<void> _consumeCrystals({
    required String userId,
    required String crystalType,
    required int amount,
    required String reason,
  }) async {
    // インベントリから減算
    final inventory = await _supabase
        .from('crystal_inventory')
        .select()
        .eq('user_id', userId)
        .eq('crystal_type', crystalType)
        .maybeSingle();
    
    if (inventory != null) {
      final newQuantity = inventory['quantity'] - amount;
      
      if (newQuantity >= 0) {
        await _supabase
            .from('crystal_inventory')
            .update({
              'quantity': newQuantity,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', inventory['id']);
        
        // ログに記録
        await _supabase
            .from('crystal_logs')
            .insert({
              'user_id': userId,
              'crystal_type': crystalType,
              'amount': -amount,
              'action': 'consumed',
              'reason': reason,
            });
      }
    }
  }
  
  /// 仲間への応援による結晶付与
  static Future<void> awardSupportCrystal({
    required String fromUserId,
    required String toUserId,
    required String habitId,
  }) async {
    try {
      // 今日すでに応援しているかチェック
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      final existingSupport = await _supabase
          .from('supports')
          .select()
          .eq('from_user_id', fromUserId)
          .eq('to_user_id', toUserId)
          .eq('habit_id', habitId)
          .gte('created_at', todayStart.toIso8601String())
          .maybeSingle();
      
      if (existingSupport != null) {
        throw Exception('今日はすでに応援済みです');
      }
      
      // 応援を記録
      await _supabase
          .from('supports')
          .insert({
            'from_user_id': fromUserId,
            'to_user_id': toUserId,
            'habit_id': habitId,
          });
      
      // 応援された側に虹結晶を付与
      await awardCrystalsForTask(
        userId: toUserId,
        streakCount: 0,
        isSupportReward: true,
      );
      
    } catch (e) {
      print('応援結晶付与エラー: $e');
      throw e;
    }
  }
}