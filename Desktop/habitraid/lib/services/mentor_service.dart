import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'dart:async';

/// 🌟 メンターシステムサービス
/// 上級者が初心者を支援する革新的なシステム
class MentorService {
  static final _supabase = supabase;
  static StreamSubscription? _mentorActivitySubscription;
  
  // メンター階級
  static const Map<String, MentorRank> mentorRanks = {
    'bronze': MentorRank('bronze', 'ブロンズメンター', 1, 3, 0),
    'silver': MentorRank('silver', 'シルバーメンター', 2, 5, 100),
    'gold': MentorRank('gold', 'ゴールドメンター', 3, 10, 500),
    'platinum': MentorRank('platinum', 'プラチナメンター', 5, 20, 1000),
    'diamond': MentorRank('diamond', 'ダイヤモンドメンター', 10, 50, 5000),
  };
  
  /// メンターとして登録
  static Future<Map<String, dynamic>> registerAsMentor({
    required String specialization, // 専門分野: fitness, study, lifestyle
    required String introduction,
    required List<String> availableSkills,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ユーザーのレベルをチェック（レベル20以上がメンターになれる）
      final character = await _supabase
          .from('characters')
          .select('level, total_exp')
          .eq('user_id', userId)
          .single();
      
      if (character['level'] < 20) {
        throw Exception('メンターになるにはレベル20以上が必要です');
      }
      
      // メンター登録
      final mentorData = {
        'user_id': userId,
        'rank': 'bronze',
        'specialization': specialization,
        'introduction': introduction,
        'available_skills': availableSkills,
        'mentor_points': 0,
        'total_disciples': 0,
        'active_disciples': 0,
        'max_disciples': 3, // ブロンズランクの上限
        'success_rate': 0.0,
        'is_premium': false,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      await _supabase.from('mentors').insert(mentorData);
      
      // 実績を付与
      await _grantAchievement(userId, 'first_mentor', 'メンター登録');
      
      return {
        'success': true,
        'rank': 'bronze',
        'message': 'メンターとして登録されました！',
        'maxDisciples': 3,
      };
    } catch (e) {
      print('メンター登録エラー: $e');
      throw e;
    }
  }
  
  /// 弟子を受け入れる
  static Future<Map<String, dynamic>> acceptDisciple({
    required String discipleId,
    String? customMessage,
  }) async {
    try {
      final mentorId = _supabase.auth.currentUser?.id;
      if (mentorId == null) throw Exception('ログインが必要です');
      
      // メンター情報を取得
      final mentor = await _supabase
          .from('mentors')
          .select()
          .eq('user_id', mentorId)
          .single();
      
      // 弟子上限チェック
      if (mentor['active_disciples'] >= mentor['max_disciples']) {
        throw Exception('弟子の上限に達しています');
      }
      
      // メンターシップ関係を作成
      final mentorshipData = {
        'mentor_id': mentorId,
        'disciple_id': discipleId,
        'status': 'active',
        'started_at': DateTime.now().toIso8601String(),
        'mentor_message': customMessage ?? 'ようこそ！一緒に頑張りましょう！',
        'progress': 0,
        'milestone_count': 0,
      };
      
      await _supabase.from('mentorships').insert(mentorshipData);
      
      // メンターの弟子数を更新
      await _supabase.from('mentors').update({
        'active_disciples': mentor['active_disciples'] + 1,
        'total_disciples': mentor['total_disciples'] + 1,
      }).eq('user_id', mentorId);
      
      // 弟子に通知を送信
      await _sendNotificationToDisciple(discipleId, mentorId, 'accepted');
      
      return {
        'success': true,
        'message': '弟子を受け入れました',
        'currentDisciples': mentor['active_disciples'] + 1,
        'maxDisciples': mentor['max_disciples'],
      };
    } catch (e) {
      print('弟子受け入れエラー: $e');
      throw e;
    }
  }
  
  /// 弟子の成長を支援（アドバイスを送る）
  static Future<Map<String, dynamic>> supportDisciple({
    required String discipleId,
    required String adviceType, // motivation, technique, challenge
    required String message,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final mentorId = _supabase.auth.currentUser?.id;
      if (mentorId == null) throw Exception('ログインが必要です');
      
      // メンターシップ関係を確認
      final mentorship = await _supabase
          .from('mentorships')
          .select()
          .eq('mentor_id', mentorId)
          .eq('disciple_id', discipleId)
          .eq('status', 'active')
          .maybeSingle();
      
      if (mentorship == null) {
        throw Exception('この弟子との関係がありません');
      }
      
      // アドバイスを記録
      final adviceData = {
        'mentorship_id': mentorship['id'],
        'mentor_id': mentorId,
        'disciple_id': discipleId,
        'advice_type': adviceType,
        'message': message,
        'metadata': metadata,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      await _supabase.from('mentor_advices').insert(adviceData);
      
      // メンターポイントを獲得
      int points = _calculateAdvicePoints(adviceType);
      await _addMentorPoints(mentorId, points);
      
      // 弟子に虹結晶を付与（仲間を助けた報酬）
      await _grantRainbowCrystalsToDisciple(discipleId, 3);
      
      return {
        'success': true,
        'pointsEarned': points,
        'message': 'アドバイスを送信しました',
        'rainbowCrystalsGranted': 3,
      };
    } catch (e) {
      print('弟子支援エラー: $e');
      throw e;
    }
  }
  
  /// メンターランキングを取得
  static Future<List<Map<String, dynamic>>> getMentorRanking({
    String period = 'monthly', // daily, weekly, monthly, all-time
    int limit = 100,
  }) async {
    try {
      String orderColumn;
      switch (period) {
        case 'daily':
          orderColumn = 'daily_points';
          break;
        case 'weekly':
          orderColumn = 'weekly_points';
          break;
        case 'monthly':
          orderColumn = 'monthly_points';
          break;
        default:
          orderColumn = 'mentor_points';
      }
      
      final response = await _supabase
          .from('mentors')
          .select('''
            *,
            user:users(username, avatar_url)
          ''')
          .order(orderColumn, ascending: false)
          .limit(limit);
      
      if (response == null || response is! List) return [];
      
      // ランキングデータを整形
      List<Map<String, dynamic>> ranking = [];
      for (int i = 0; i < response.length; i++) {
        final mentor = response[i];
        ranking.add({
          'rank': i + 1,
          'mentorId': mentor['user_id'],
          'username': mentor['user']?['username'] ?? 'Unknown',
          'avatar': mentor['user']?['avatar_url'],
          'mentorRank': mentor['rank'],
          'points': mentor[orderColumn] ?? 0,
          'totalPoints': mentor['mentor_points'] ?? 0,
          'disciples': mentor['active_disciples'] ?? 0,
          'successRate': mentor['success_rate'] ?? 0.0,
          'specialization': mentor['specialization'],
          'isPremium': mentor['is_premium'] ?? false,
        });
      }
      
      return ranking;
    } catch (e) {
      print('ランキング取得エラー: $e');
      return [];
    }
  }
  
  /// プレミアムメンターにアップグレード（月額1000円）
  static Future<Map<String, dynamic>> upgradeToPremiumMentor() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final mentor = await _supabase
          .from('mentors')
          .select()
          .eq('user_id', userId)
          .single();
      
      // プレミアムメンターの特典を適用
      final upgradedData = {
        'is_premium': true,
        'max_disciples': mentor['max_disciples'] * 2, // 弟子上限2倍
        'premium_started_at': DateTime.now().toIso8601String(),
        'premium_features': {
          'advanced_analytics': true,
          'priority_matching': true,
          'exclusive_badges': true,
          'custom_advice_templates': true,
          'video_guidance': true,
        },
      };
      
      await _supabase
          .from('mentors')
          .update(upgradedData)
          .eq('user_id', userId);
      
      // 特別バッジを付与
      await _grantAchievement(userId, 'premium_mentor', 'プレミアムメンター');
      
      return {
        'success': true,
        'newMaxDisciples': mentor['max_disciples'] * 2,
        'features': upgradedData['premium_features'],
        'message': 'プレミアムメンターにアップグレードしました！',
      };
    } catch (e) {
      print('プレミアムアップグレードエラー: $e');
      throw e;
    }
  }
  
  /// 弟子の成長に基づく報酬を計算・付与
  static Future<Map<String, dynamic>> calculateMentorRewards({
    required String mentorId,
    required String discipleId,
    required String achievement, // level_up, streak_7, streak_30, first_raid
  }) async {
    try {
      // 報酬の計算
      Map<String, dynamic> rewards = {};
      int mentorPoints = 0;
      List<String> unlockedItems = [];
      
      switch (achievement) {
        case 'level_up':
          mentorPoints = 100;
          rewards['crystals'] = {'gold': 5};
          break;
        case 'streak_7':
          mentorPoints = 200;
          rewards['crystals'] = {'gold': 10};
          break;
        case 'streak_30':
          mentorPoints = 1000;
          rewards['crystals'] = {'rainbow': 10};
          unlockedItems.add('legendary_mentor_badge');
          break;
        case 'first_raid':
          mentorPoints = 150;
          rewards['crystals'] = {'green': 20};
          break;
      }
      
      // メンターポイントを付与
      await _addMentorPoints(mentorId, mentorPoints);
      
      // クリスタル報酬を付与
      if (rewards['crystals'] != null) {
        await _grantCrystalsToMentor(mentorId, rewards['crystals']);
      }
      
      // アイテムをアンロック
      for (String item in unlockedItems) {
        await _unlockMentorItem(mentorId, item);
      }
      
      // 成功率を更新
      await _updateMentorSuccessRate(mentorId);
      
      return {
        'success': true,
        'mentorPoints': mentorPoints,
        'crystals': rewards['crystals'],
        'unlockedItems': unlockedItems,
        'achievement': achievement,
      };
    } catch (e) {
      print('メンター報酬計算エラー: $e');
      throw e;
    }
  }
  
  /// メンタースキルを使用
  static Future<bool> useMentorSkill({
    required String skillId,
    required String targetId, // 弟子ID
    Map<String, dynamic>? parameters,
  }) async {
    try {
      final mentorId = _supabase.auth.currentUser?.id;
      if (mentorId == null) throw Exception('ログインが必要です');
      
      // スキルデータを取得
      final skill = await _supabase
          .from('mentor_skills')
          .select()
          .eq('id', skillId)
          .single();
      
      // スキルの使用条件をチェック
      if (skill['required_rank'] != null) {
        final mentor = await _supabase
            .from('mentors')
            .select('rank')
            .eq('user_id', mentorId)
            .single();
        
        if (!_isRankSufficient(mentor['rank'], skill['required_rank'])) {
          throw Exception('ランクが不足しています');
        }
      }
      
      // スキル効果を適用
      await _applyMentorSkillEffect(
        skillId: skillId,
        mentorId: mentorId,
        targetId: targetId,
        effect: skill['effect'],
        parameters: parameters,
      );
      
      // スキル使用ログを記録
      await _supabase.from('mentor_skill_usage').insert({
        'mentor_id': mentorId,
        'skill_id': skillId,
        'target_id': targetId,
        'parameters': parameters,
        'used_at': DateTime.now().toIso8601String(),
      });
      
      return true;
    } catch (e) {
      print('メンタースキル使用エラー: $e');
      return false;
    }
  }
  
  // === プライベートメソッド ===
  
  static int _calculateAdvicePoints(String adviceType) {
    switch (adviceType) {
      case 'motivation':
        return 10;
      case 'technique':
        return 20;
      case 'challenge':
        return 30;
      default:
        return 5;
    }
  }
  
  static Future<void> _addMentorPoints(String mentorId, int points) async {
    final mentor = await _supabase
        .from('mentors')
        .select('mentor_points, daily_points, weekly_points, monthly_points')
        .eq('user_id', mentorId)
        .single();
    
    await _supabase.from('mentors').update({
      'mentor_points': (mentor['mentor_points'] ?? 0) + points,
      'daily_points': (mentor['daily_points'] ?? 0) + points,
      'weekly_points': (mentor['weekly_points'] ?? 0) + points,
      'monthly_points': (mentor['monthly_points'] ?? 0) + points,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', mentorId);
    
    // ランクアップチェック
    await _checkAndUpgradeRank(mentorId);
  }
  
  static Future<void> _checkAndUpgradeRank(String mentorId) async {
    final mentor = await _supabase
        .from('mentors')
        .select('mentor_points, rank')
        .eq('user_id', mentorId)
        .single();
    
    final currentPoints = mentor['mentor_points'] ?? 0;
    final currentRank = mentor['rank'] ?? 'bronze';
    
    String newRank = currentRank;
    
    if (currentPoints >= 5000 && currentRank != 'diamond') {
      newRank = 'diamond';
    } else if (currentPoints >= 1000 && currentRank != 'platinum' && currentRank != 'diamond') {
      newRank = 'platinum';
    } else if (currentPoints >= 500 && !['gold', 'platinum', 'diamond'].contains(currentRank)) {
      newRank = 'gold';
    } else if (currentPoints >= 100 && currentRank == 'bronze') {
      newRank = 'silver';
    }
    
    if (newRank != currentRank) {
      final rankData = mentorRanks[newRank]!;
      await _supabase.from('mentors').update({
        'rank': newRank,
        'max_disciples': rankData.maxDisciples,
      }).eq('user_id', mentorId);
      
      // ランクアップ通知
      await _sendRankUpNotification(mentorId, newRank);
    }
  }
  
  static Future<void> _grantRainbowCrystalsToDisciple(String discipleId, int amount) async {
    // crystal_service_v2の機能を使用
    await _supabase.rpc('add_crystals', params: {
      'p_user_id': discipleId,
      'p_crystal_type': 'rainbow',
      'p_amount': amount,
      'p_reason': 'mentor_support',
    });
  }
  
  static Future<void> _grantCrystalsToMentor(
    String mentorId,
    Map<String, dynamic> crystals,
  ) async {
    for (var entry in crystals.entries) {
      await _supabase.rpc('add_crystals', params: {
        'p_user_id': mentorId,
        'p_crystal_type': entry.key,
        'p_amount': entry.value,
        'p_reason': 'mentor_reward',
      });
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
  
  static Future<void> _sendNotificationToDisciple(
    String discipleId,
    String mentorId,
    String type,
  ) async {
    await _supabase.from('notifications').insert({
      'user_id': discipleId,
      'type': 'mentor_$type',
      'title': 'メンターからの通知',
      'message': type == 'accepted' ? 'メンターがあなたを弟子として受け入れました！' : '',
      'metadata': {'mentor_id': mentorId},
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static Future<void> _sendRankUpNotification(String mentorId, String newRank) async {
    final rankData = mentorRanks[newRank]!;
    await _supabase.from('notifications').insert({
      'user_id': mentorId,
      'type': 'mentor_rank_up',
      'title': 'メンターランクアップ！',
      'message': '${rankData.displayName}に昇格しました！',
      'metadata': {'new_rank': newRank},
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static Future<void> _updateMentorSuccessRate(String mentorId) async {
    // 弟子の成長データから成功率を計算
    final mentorships = await _supabase
        .from('mentorships')
        .select('progress')
        .eq('mentor_id', mentorId);
    
    if (mentorships == null || mentorships.isEmpty) return;
    
    double totalProgress = 0;
    for (var m in mentorships) {
      totalProgress += (m['progress'] ?? 0);
    }
    
    double successRate = (totalProgress / mentorships.length).clamp(0, 100);
    
    await _supabase.from('mentors').update({
      'success_rate': successRate,
    }).eq('user_id', mentorId);
  }
  
  static Future<void> _unlockMentorItem(String mentorId, String itemId) async {
    await _supabase.from('mentor_unlocked_items').insert({
      'mentor_id': mentorId,
      'item_id': itemId,
      'unlocked_at': DateTime.now().toIso8601String(),
    });
  }
  
  static bool _isRankSufficient(String currentRank, String requiredRank) {
    final rankOrder = ['bronze', 'silver', 'gold', 'platinum', 'diamond'];
    return rankOrder.indexOf(currentRank) >= rankOrder.indexOf(requiredRank);
  }
  
  static Future<void> _applyMentorSkillEffect({
    required String skillId,
    required String mentorId,
    required String targetId,
    required Map<String, dynamic> effect,
    Map<String, dynamic>? parameters,
  }) async {
    // スキル効果の適用ロジック
    switch (effect['type']) {
      case 'exp_boost':
        await _supabase.rpc('apply_exp_boost', params: {
          'p_user_id': targetId,
          'p_multiplier': effect['multiplier'] ?? 1.5,
          'p_duration_hours': effect['duration'] ?? 24,
        });
        break;
      
      case 'stamina_restore':
        await _supabase.rpc('restore_stamina', params: {
          'p_user_id': targetId,
          'p_amount': effect['amount'] ?? 50,
        });
        break;
      
      case 'motivation_boost':
        await _supabase.rpc('apply_motivation_boost', params: {
          'p_user_id': targetId,
          'p_boost_percentage': effect['percentage'] ?? 20,
        });
        break;
    }
  }
}

/// メンターランククラス
class MentorRank {
  final String id;
  final String displayName;
  final int expMultiplier;
  final int maxDisciples;
  final int requiredPoints;
  
  const MentorRank(
    this.id,
    this.displayName,
    this.expMultiplier,
    this.maxDisciples,
    this.requiredPoints,
  );
}