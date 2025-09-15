import 'package:supabase_flutter/supabase_flutter.dart';

class BattleService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Get user's battle points
  Future<int> getUserBattlePoints() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      final response = await _supabase
          .from('users')
          .select('total_points, battle_points_used')
          .eq('id', userId)
          .single();
      
      final totalPoints = response['total_points'] ?? 0;
      final pointsUsed = response['battle_points_used'] ?? 0;
      
      return totalPoints - pointsUsed;
    } catch (e) {
      throw Exception('Failed to get battle points: $e');
    }
  }
  
  // Use battle points
  Future<bool> useBattlePoints(int amount) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // Check if user has enough points
      final currentBP = await getUserBattlePoints();
      if (currentBP < amount) {
        throw Exception('Insufficient battle points');
      }
      
      // Update battle_points_used
      final response = await _supabase
          .from('users')
          .select('battle_points_used')
          .eq('id', userId)
          .single();
      
      final currentUsed = response['battle_points_used'] ?? 0;
      
      await _supabase
          .from('users')
          .update({'battle_points_used': currentUsed + amount})
          .eq('id', userId);
      
      return true;
    } catch (e) {
      throw Exception('Failed to use battle points: $e');
    }
  }
  
  // Get current raid boss
  Future<Map<String, dynamic>?> getCurrentRaidBoss() async {
    try {
      // シンプルにすべてのレイドボスを取得して最初のものを返す
      final response = await _supabase
          .from('raid_bosses')
          .select()
          .order('created_at', ascending: false);
      
      if (response == null || response.isEmpty) {
        return null;
      }
      
      // 最初のアクティブで未討伐のボスを探す
      for (final boss in response) {
        if (boss['is_active'] == true && boss['defeated'] == false) {
          return Map<String, dynamic>.from(boss);
        }
      }
      
      // アクティブなボスがなければ最初のボスを返す（デバッグ用）
      return Map<String, dynamic>.from(response.first);
    } catch (e) {
      print('Error fetching raid boss: $e');
      return null;
    }
  }
  
  // Attack raid boss
  Future<Map<String, dynamic>> attackRaidBoss({
    required String bossId,
    required int bpUsed,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');
      
      // Use battle points
      await useBattlePoints(bpUsed);
      
      // Calculate damage (1 BP = 10 damage base)
      final baseDamage = bpUsed * 10;
      final randomMultiplier = 0.8 + (0.4 * (DateTime.now().millisecondsSinceEpoch % 100) / 100);
      final damage = (baseDamage * randomMultiplier).round();
      
      // Record attack
      await _supabase.from('raid_attacks').insert({
        'user_id': userId,
        'boss_id': bossId,
        'damage': damage,
        'bp_used': bpUsed,
        'attacked_at': DateTime.now().toIso8601String(),
      });
      
      // Update boss HP
      final bossResponse = await _supabase
          .from('raid_bosses')
          .select('current_hp, max_hp')
          .eq('id', bossId)
          .single();
      
      final currentHp = bossResponse['current_hp'] ?? 0;
      final newHp = (currentHp - damage).clamp(0, bossResponse['max_hp']);
      
      await _supabase
          .from('raid_bosses')
          .update({
            'current_hp': newHp,
            'defeated': newHp <= 0,
            'defeated_at': newHp <= 0 ? DateTime.now().toIso8601String() : null,
          })
          .eq('id', bossId);
      
      return {
        'damage': damage,
        'boss_hp': newHp,
        'defeated': newHp <= 0,
      };
    } catch (e) {
      throw Exception('Failed to attack raid boss: $e');
    }
  }
  
  // Get raid ranking
  Future<List<Map<String, dynamic>>> getRaidRanking({
    required String bossId,
    int limit = 10,
  }) async {
    try {
      final response = await _supabase
          .from('raid_attacks')
          .select('user_id, damage, users!inner(username)')
          .eq('boss_id', bossId)
          .order('damage', ascending: false)
          .limit(limit);
      
      // Aggregate damage by user
      final Map<String, dynamic> userDamage = {};
      for (final attack in response) {
        final userId = attack['user_id'];
        final damage = attack['damage'] ?? 0;
        final username = attack['users']['username'] ?? 'Unknown';
        
        if (userDamage.containsKey(userId)) {
          userDamage[userId]['total_damage'] += damage;
        } else {
          userDamage[userId] = {
            'user_id': userId,
            'username': username,
            'total_damage': damage,
          };
        }
      }
      
      // Sort by total damage
      final ranking = userDamage.values.toList()
        ..sort((a, b) => b['total_damage'].compareTo(a['total_damage']));
      
      return ranking.take(limit).toList().cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('Failed to get raid ranking: $e');
    }
  }
}