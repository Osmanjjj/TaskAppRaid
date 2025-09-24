import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'dart:async';
import 'dart:math';

/// 🎮 バトルパスシステムサービス
/// 月額800円のプレミアムトラック付き進行型報酬システム
class BattlePassService {
  static final _supabase = supabase;
  static const int maxTier = 100;
  static const int expPerTier = 1000;
  static const int seasonDurationDays = 90; // 3ヶ月のシーズン
  
  // バトルパス価格（円）
  static const int battlePassPrice = 800;
  static const int battlePassPlusPrice = 1500; // 20ティアブースト付き
  static const int tierSkipPrice = 100; // 1ティアスキップ
  
  /// 現在のシーズン情報を取得
  static Future<Map<String, dynamic>> getCurrentSeason() async {
    try {
      final response = await _supabase
          .from('battle_pass_seasons')
          .select()
          .eq('is_active', true)
          .maybeSingle();
      
      if (response == null) {
        // アクティブなシーズンがない場合は新規作成
        return await _createNewSeason();
      }
      
      final endDate = DateTime.parse(response['end_date']);
      final now = DateTime.now();
      
      if (now.isAfter(endDate)) {
        // シーズン終了処理
        await _endSeason(response['id']);
        return await _createNewSeason();
      }
      
      return {
        'id': response['id'],
        'name': response['name'],
        'theme': response['theme'],
        'startDate': DateTime.parse(response['start_date']),
        'endDate': endDate,
        'daysRemaining': endDate.difference(now).inDays,
        'totalTiers': maxTier,
        'featuredRewards': response['featured_rewards'] ?? [],
      };
    } catch (e) {
      print('シーズン情報取得エラー: $e');
      throw e;
    }
  }
  
  /// ユーザーのバトルパス進行状況を取得
  static Future<Map<String, dynamic>> getUserProgress() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final season = await getCurrentSeason();
      
      // ユーザーのバトルパス情報を取得
      final response = await _supabase
          .from('user_battle_pass')
          .select()
          .eq('user_id', userId)
          .eq('season_id', season['id'])
          .maybeSingle();
      
      if (response == null) {
        // 初回作成
        return await _createUserBattlePass(userId, season['id']);
      }
      
      // 獲得可能な報酬を計算
      final availableRewards = await _calculateAvailableRewards(
        response['current_tier'],
        response['is_premium'],
      );
      
      // 今日のチャレンジ進捗
      final dailyChallenges = await _getDailyChallenges(userId);
      final weeklyChallenges = await _getWeeklyChallenges(userId);
      
      return {
        'seasonId': season['id'],
        'seasonName': season['name'],
        'currentTier': response['current_tier'] ?? 1,
        'currentExp': response['current_exp'] ?? 0,
        'expToNextTier': expPerTier - (response['current_exp'] ?? 0),
        'isPremium': response['is_premium'] ?? false,
        'premiumType': response['premium_type'], // normal, plus
        'totalExp': response['total_exp'] ?? 0,
        'claimedRewards': response['claimed_rewards'] ?? [],
        'availableRewards': availableRewards,
        'dailyChallenges': dailyChallenges,
        'weeklyChallenges': weeklyChallenges,
        'completionPercentage': ((response['current_tier'] ?? 1) / maxTier * 100).round(),
        'daysRemaining': season['daysRemaining'],
      };
    } catch (e) {
      print('バトルパス進行状況取得エラー: $e');
      throw e;
    }
  }
  
  /// バトルパスを購入
  static Future<Map<String, dynamic>> purchaseBattlePass({
    String type = 'normal', // normal, plus
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final season = await getCurrentSeason();
      final progress = await getUserProgress();
      
      if (progress['isPremium']) {
        throw Exception('既にバトルパスを購入済みです');
      }
      
      // 購入処理（実際の決済はRevenueCat経由）
      int tierBoost = 0;
      String premiumType = type;
      
      if (type == 'plus') {
        tierBoost = 20; // 20ティアブースト
      }
      
      // バトルパスをアクティベート
      await _supabase.from('user_battle_pass').update({
        'is_premium': true,
        'premium_type': premiumType,
        'current_tier': progress['currentTier'] + tierBoost,
        'premium_purchased_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId).eq('season_id', season['id']);
      
      // 限定報酬を即座に付与
      await _grantPremiumPurchaseRewards(userId, type);
      
      // 実績を付与
      await _grantAchievement(userId, 'first_battle_pass', 'バトルパス購入');
      
      return {
        'success': true,
        'type': type,
        'tierBoost': tierBoost,
        'newTier': progress['currentTier'] + tierBoost,
        'message': type == 'plus' 
            ? 'バトルパス+を購入しました！20ティアブーストを獲得！'
            : 'バトルパスを購入しました！',
        'instantRewards': await _getInstantPremiumRewards(type),
      };
    } catch (e) {
      print('バトルパス購入エラー: $e');
      throw e;
    }
  }
  
  /// デイリーチャレンジ
  static Future<List<Map<String, dynamic>>> _getDailyChallenges(String userId) async {
    try {
      final today = DateTime.now();
      final dateString = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      
      // 今日のチャレンジを取得または生成
      var challenges = await _supabase
          .from('battle_pass_daily_challenges')
          .select()
          .eq('user_id', userId)
          .eq('date', dateString);
      
      if (challenges == null || challenges.isEmpty) {
        // 新規生成
        challenges = await _generateDailyChallenges(userId, dateString);
      }
      
      return (challenges as List).map((c) => {
        'id': c['id'],
        'type': c['challenge_type'],
        'description': c['description'],
        'requirement': c['requirement'],
        'progress': c['progress'] ?? 0,
        'completed': c['completed'] ?? false,
        'expReward': c['exp_reward'] ?? 100,
        'crystalReward': c['crystal_reward'],
      }).toList();
    } catch (e) {
      print('デイリーチャレンジ取得エラー: $e');
      return [];
    }
  }
  
  /// ウィークリーチャレンジ
  static Future<List<Map<String, dynamic>>> _getWeeklyChallenges(String userId) async {
    try {
      final now = DateTime.now();
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      final weekEnd = weekStart.add(Duration(days: 6));
      
      // 今週のチャレンジを取得
      var challenges = await _supabase
          .from('battle_pass_weekly_challenges')
          .select()
          .eq('user_id', userId)
          .gte('week_start', weekStart.toIso8601String())
          .lte('week_start', weekEnd.toIso8601String());
      
      if (challenges == null || challenges.isEmpty) {
        // 新規生成
        challenges = await _generateWeeklyChallenges(userId, weekStart);
      }
      
      return (challenges as List).map((c) => {
        'id': c['id'],
        'type': c['challenge_type'],
        'description': c['description'],
        'requirement': c['requirement'],
        'progress': c['progress'] ?? 0,
        'completed': c['completed'] ?? false,
        'expReward': c['exp_reward'] ?? 500,
        'crystalReward': c['crystal_reward'],
      }).toList();
    } catch (e) {
      print('ウィークリーチャレンジ取得エラー: $e');
      return [];
    }
  }
  
  /// チャレンジ進捗を更新
  static Future<Map<String, dynamic>> updateChallengeProgress({
    required String challengeId,
    required String type, // daily, weekly
    required int progress,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final table = type == 'daily' 
          ? 'battle_pass_daily_challenges'
          : 'battle_pass_weekly_challenges';
      
      // チャレンジ情報を取得
      final challenge = await _supabase
          .from(table)
          .select()
          .eq('id', challengeId)
          .eq('user_id', userId)
          .single();
      
      final currentProgress = challenge['progress'] ?? 0;
      final requirement = challenge['requirement'] ?? 1;
      final newProgress = (currentProgress + progress).clamp(0, requirement);
      
      // 進捗を更新
      await _supabase.from(table).update({
        'progress': newProgress,
        'completed': newProgress >= requirement,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', challengeId);
      
      // 完了時の報酬付与
      if (newProgress >= requirement && currentProgress < requirement) {
        await _grantChallengeRewards(
          userId: userId,
          expReward: challenge['exp_reward'] ?? 100,
          crystalReward: challenge['crystal_reward'],
        );
        
        return {
          'completed': true,
          'expEarned': challenge['exp_reward'] ?? 100,
          'crystalEarned': challenge['crystal_reward'],
          'message': 'チャレンジ完了！',
        };
      }
      
      return {
        'completed': false,
        'progress': newProgress,
        'requirement': requirement,
        'percentage': (newProgress / requirement * 100).round(),
      };
    } catch (e) {
      print('チャレンジ進捗更新エラー: $e');
      throw e;
    }
  }
  
  /// ティアをスキップ（課金）
  static Future<Map<String, dynamic>> skipTier({int count = 1}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final progress = await getUserProgress();
      final currentTier = progress['currentTier'] ?? 1;
      
      if (currentTier + count > maxTier) {
        throw Exception('最大ティアを超えることはできません');
      }
      
      final totalCost = tierSkipPrice * count;
      
      // ティアをスキップ
      final season = await getCurrentSeason();
      await _supabase.from('user_battle_pass').update({
        'current_tier': currentTier + count,
        'current_exp': 0,
        'total_exp': (currentTier + count) * expPerTier,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId).eq('season_id', season['id']);
      
      // スキップした分の報酬を付与
      await _grantTierRewards(userId, currentTier + 1, currentTier + count);
      
      return {
        'success': true,
        'skippedTiers': count,
        'newTier': currentTier + count,
        'cost': totalCost,
        'message': '$countティアをスキップしました',
      };
    } catch (e) {
      print('ティアスキップエラー: $e');
      throw e;
    }
  }
  
  /// 習慣完了時の経験値獲得
  static Future<Map<String, dynamic>> addExperienceFromHabit({
    required String habitId,
    required int baseExp,
    Map<String, dynamic>? bonuses,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final progress = await getUserProgress();
      
      // ボーナス計算
      double multiplier = 1.0;
      if (bonuses != null) {
        if (bonuses['perfectTiming'] == true) multiplier *= 1.5;
        if (bonuses['streakBonus'] == true) multiplier *= 1.2;
        if (bonuses['difficultyHard'] == true) multiplier *= 1.5;
      }
      
      // プレミアムボーナス
      if (progress['isPremium']) {
        multiplier *= 1.5; // プレミアム50%ボーナス
      }
      
      final earnedExp = (baseExp * multiplier).round();
      final currentExp = progress['currentExp'] ?? 0;
      final currentTier = progress['currentTier'] ?? 1;
      
      // 新しい経験値とティアを計算
      int newExp = currentExp + earnedExp;
      int newTier = currentTier;
      int tiersGained = 0;
      
      while (newExp >= expPerTier && newTier < maxTier) {
        newExp -= expPerTier;
        newTier++;
        tiersGained++;
      }
      
      // 進捗を更新
      final season = await getCurrentSeason();
      await _supabase.from('user_battle_pass').update({
        'current_exp': newExp,
        'current_tier': newTier,
        'total_exp': (progress['totalExp'] ?? 0) + earnedExp,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', userId).eq('season_id', season['id']);
      
      // ティアアップ報酬を付与
      if (tiersGained > 0) {
        await _grantTierRewards(userId, currentTier + 1, newTier);
      }
      
      return {
        'expEarned': earnedExp,
        'currentExp': newExp,
        'currentTier': newTier,
        'tiersGained': tiersGained,
        'multiplier': multiplier,
        'message': tiersGained > 0 
            ? 'ティア$newTierに到達！新しい報酬が解放されました！'
            : '経験値+$earnedExp',
      };
    } catch (e) {
      print('バトルパス経験値追加エラー: $e');
      throw e;
    }
  }
  
  // === プライベートメソッド ===
  
  static Future<Map<String, dynamic>> _createNewSeason() async {
    final now = DateTime.now();
    final endDate = now.add(Duration(days: seasonDurationDays));
    
    // シーズンテーマをランダムに選択
    final themes = ['勇者の旅路', '魔法使いの試練', '竜騎士の栄光', '忍者の道', '海賊の冒険'];
    final theme = themes[Random().nextInt(themes.length)];
    
    final seasonData = {
      'name': 'シーズン${now.year}${now.month}',
      'theme': theme,
      'start_date': now.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_active': true,
      'featured_rewards': _generateFeaturedRewards(theme),
      'created_at': now.toIso8601String(),
    };
    
    final response = await _supabase
        .from('battle_pass_seasons')
        .insert(seasonData)
        .select()
        .single();
    
    return {
      'id': response['id'],
      'name': response['name'],
      'theme': response['theme'],
      'startDate': now,
      'endDate': endDate,
      'daysRemaining': seasonDurationDays,
      'totalTiers': maxTier,
      'featuredRewards': response['featured_rewards'],
    };
  }
  
  static Future<void> _endSeason(String seasonId) async {
    // シーズン終了処理
    await _supabase.from('battle_pass_seasons').update({
      'is_active': false,
      'ended_at': DateTime.now().toIso8601String(),
    }).eq('id', seasonId);
    
    // 参加者に終了報酬を配布
    await _distributeSeasonEndRewards(seasonId);
  }
  
  static Future<Map<String, dynamic>> _createUserBattlePass(
    String userId,
    String seasonId,
  ) async {
    final data = {
      'user_id': userId,
      'season_id': seasonId,
      'current_tier': 1,
      'current_exp': 0,
      'total_exp': 0,
      'is_premium': false,
      'claimed_rewards': [],
      'created_at': DateTime.now().toIso8601String(),
    };
    
    await _supabase.from('user_battle_pass').insert(data);
    
    return {
      'seasonId': seasonId,
      'currentTier': 1,
      'currentExp': 0,
      'expToNextTier': expPerTier,
      'isPremium': false,
      'totalExp': 0,
      'claimedRewards': [],
      'availableRewards': [],
      'completionPercentage': 0,
    };
  }
  
  static Future<List<Map<String, dynamic>>> _calculateAvailableRewards(
    int currentTier,
    bool isPremium,
  ) async {
    final rewards = <Map<String, dynamic>>[];
    
    // 各ティアの報酬を取得
    for (int tier = 1; tier <= currentTier; tier++) {
      // フリートラック報酬
      rewards.add({
        'tier': tier,
        'type': 'free',
        'rewards': _getTierRewards(tier, false),
      });
      
      // プレミアムトラック報酬
      if (isPremium) {
        rewards.add({
          'tier': tier,
          'type': 'premium',
          'rewards': _getTierRewards(tier, true),
        });
      }
    }
    
    return rewards;
  }
  
  static Map<String, dynamic> _getTierRewards(int tier, bool isPremium) {
    final rewards = <String, dynamic>{};
    
    if (isPremium) {
      // プレミアム報酬
      if (tier % 10 == 0) {
        // 10ティアごとに限定キャラ
        rewards['character'] = 'legendary_tier_$tier';
        rewards['crystals'] = {'rainbow': 10};
      } else if (tier % 5 == 0) {
        // 5ティアごとに大量クリスタル
        rewards['crystals'] = {'gold': 20, 'green': 30};
        rewards['skill'] = 'special_skill_tier_$tier';
      } else {
        // 通常ティア
        rewards['crystals'] = {'blue': 10, 'green': 5};
        rewards['stamina'] = 50;
      }
    } else {
      // 無料報酬
      if (tier % 10 == 0) {
        rewards['crystals'] = {'green': 10};
      } else if (tier % 5 == 0) {
        rewards['crystals'] = {'blue': 20};
      } else {
        rewards['crystals'] = {'blue': 5};
      }
    }
    
    return rewards;
  }
  
  static Future<List<Map<String, dynamic>>> _generateDailyChallenges(
    String userId,
    String date,
  ) async {
    final challenges = [
      {
        'user_id': userId,
        'date': date,
        'challenge_type': 'complete_habits',
        'description': '習慣を3つ完了する',
        'requirement': 3,
        'progress': 0,
        'exp_reward': 100,
        'crystal_reward': {'blue': 5},
      },
      {
        'user_id': userId,
        'date': date,
        'challenge_type': 'perfect_timing',
        'description': 'パーフェクトタイミングで習慣を完了',
        'requirement': 1,
        'progress': 0,
        'exp_reward': 150,
        'crystal_reward': {'green': 2},
      },
      {
        'user_id': userId,
        'date': date,
        'challenge_type': 'support_friend',
        'description': 'フレンドを応援する',
        'requirement': 1,
        'progress': 0,
        'exp_reward': 50,
        'crystal_reward': {'rainbow': 1},
      },
    ];
    
    for (var challenge in challenges) {
      await _supabase.from('battle_pass_daily_challenges').insert(challenge);
    }
    
    return challenges;
  }
  
  static Future<List<Map<String, dynamic>>> _generateWeeklyChallenges(
    String userId,
    DateTime weekStart,
  ) async {
    final challenges = [
      {
        'user_id': userId,
        'week_start': weekStart.toIso8601String(),
        'challenge_type': 'weekly_streak',
        'description': '7日間連続で習慣を完了',
        'requirement': 7,
        'progress': 0,
        'exp_reward': 1000,
        'crystal_reward': {'gold': 5},
      },
      {
        'user_id': userId,
        'week_start': weekStart.toIso8601String(),
        'challenge_type': 'raid_participation',
        'description': 'レイドバトルに5回参加',
        'requirement': 5,
        'progress': 0,
        'exp_reward': 500,
        'crystal_reward': {'green': 10},
      },
      {
        'user_id': userId,
        'week_start': weekStart.toIso8601String(),
        'challenge_type': 'guild_contribution',
        'description': 'ギルドに1000ポイント貢献',
        'requirement': 1000,
        'progress': 0,
        'exp_reward': 750,
        'crystal_reward': {'gold': 3},
      },
    ];
    
    for (var challenge in challenges) {
      await _supabase.from('battle_pass_weekly_challenges').insert(challenge);
    }
    
    return challenges;
  }
  
  static Future<void> _grantChallengeRewards({
    required String userId,
    required int expReward,
    Map<String, dynamic>? crystalReward,
  }) async {
    // バトルパス経験値を追加
    await addExperienceFromHabit(
      habitId: 'challenge_completion',
      baseExp: expReward,
    );
    
    // クリスタル報酬を付与
    if (crystalReward != null) {
      for (var entry in crystalReward.entries) {
        await _supabase.rpc('add_crystals', params: {
          'p_user_id': userId,
          'p_crystal_type': entry.key,
          'p_amount': entry.value,
          'p_reason': 'battle_pass_challenge',
        });
      }
    }
  }
  
  static Future<void> _grantTierRewards(String userId, int fromTier, int toTier) async {
    for (int tier = fromTier; tier <= toTier; tier++) {
      // フリー報酬
      final freeRewards = _getTierRewards(tier, false);
      await _grantRewards(userId, freeRewards);
      
      // プレミアム報酬（該当する場合）
      final progress = await getUserProgress();
      if (progress['isPremium']) {
        final premiumRewards = _getTierRewards(tier, true);
        await _grantRewards(userId, premiumRewards);
      }
    }
  }
  
  static Future<void> _grantRewards(String userId, Map<String, dynamic> rewards) async {
    // クリスタル付与
    if (rewards['crystals'] != null) {
      for (var entry in rewards['crystals'].entries) {
        await _supabase.rpc('add_crystals', params: {
          'p_user_id': userId,
          'p_crystal_type': entry.key,
          'p_amount': entry.value,
          'p_reason': 'battle_pass_tier',
        });
      }
    }
    
    // キャラクター付与
    if (rewards['character'] != null) {
      await _supabase.from('inventory_items').insert({
        'user_id': userId,
        'item_type': 'character',
        'item_id': rewards['character'],
        'quantity': 1,
        'obtained_at': DateTime.now().toIso8601String(),
      });
    }
    
    // スキル付与
    if (rewards['skill'] != null) {
      await _supabase.from('user_skills').insert({
        'user_id': userId,
        'skill_id': rewards['skill'],
        'unlocked_at': DateTime.now().toIso8601String(),
      });
    }
    
    // スタミナ付与
    if (rewards['stamina'] != null) {
      await _supabase.rpc('add_stamina', params: {
        'p_user_id': userId,
        'p_amount': rewards['stamina'],
        'p_reason': 'battle_pass_reward',
      });
    }
  }
  
  static Future<void> _grantPremiumPurchaseRewards(String userId, String type) async {
    final rewards = await _getInstantPremiumRewards(type);
    await _grantRewards(userId, rewards);
  }
  
  static Future<Map<String, dynamic>> _getInstantPremiumRewards(String type) async {
    if (type == 'plus') {
      return {
        'crystals': {'rainbow': 20, 'gold': 50},
        'character': 'premium_legendary_character',
        'skill': 'premium_ultimate_skill',
        'stamina': 200,
      };
    } else {
      return {
        'crystals': {'gold': 20, 'green': 30},
        'character': 'premium_epic_character',
        'stamina': 100,
      };
    }
  }
  
  static List<Map<String, dynamic>> _generateFeaturedRewards(String theme) {
    return [
      {
        'tier': 20,
        'name': '$themeの紋章',
        'type': 'badge',
        'rarity': 'epic',
      },
      {
        'tier': 50,
        'name': '$themeの守護者',
        'type': 'character',
        'rarity': 'legendary',
      },
      {
        'tier': 75,
        'name': '$themeの秘技',
        'type': 'skill',
        'rarity': 'mythic',
      },
      {
        'tier': 100,
        'name': '$themeの伝説',
        'type': 'title',
        'rarity': 'mythic',
      },
    ];
  }
  
  static Future<void> _distributeSeasonEndRewards(String seasonId) async {
    // シーズン終了時の報酬配布ロジック
    final participants = await _supabase
        .from('user_battle_pass')
        .select('user_id, current_tier, is_premium')
        .eq('season_id', seasonId);
    
    for (var participant in participants) {
      final tier = participant['current_tier'] ?? 1;
      final isPremium = participant['is_premium'] ?? false;
      
      // ティアに応じた終了報酬
      Map<String, dynamic> endRewards = {};
      
      if (tier >= 100) {
        endRewards['title'] = 'season_champion';
        endRewards['crystals'] = {'rainbow': 50};
      } else if (tier >= 75) {
        endRewards['title'] = 'season_veteran';
        endRewards['crystals'] = {'rainbow': 25};
      } else if (tier >= 50) {
        endRewards['title'] = 'season_warrior';
        endRewards['crystals'] = {'gold': 50};
      }
      
      if (isPremium) {
        // プレミアム追加報酬
        endRewards['exclusive_frame'] = 'season_premium_frame';
      }
      
      await _grantRewards(participant['user_id'], endRewards);
    }
  }
  
  static Future<void> _grantAchievement(String userId, String achievementId, String reason) async {
    await _supabase.from('user_achievements').insert({
      'user_id': userId,
      'achievement_id': achievementId,
      'earned_at': DateTime.now().toIso8601String(),
      'reason': reason,
    });
  }
}