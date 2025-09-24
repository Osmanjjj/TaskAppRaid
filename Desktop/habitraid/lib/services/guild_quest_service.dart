import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'dart:async';
import 'dart:math';

/// 🏆 ギルドクエストシステムサービス
/// 週替りの公開ギルド自動参加とギルド対抗戦
class GuildQuestService {
  static final _supabase = supabase;
  static Timer? _questRotationTimer;
  static Timer? _guildWarTimer;
  
  // ギルドクエストタイプ
  static const List<Map<String, dynamic>> questTemplates = [
    {
      'id': 'exercise_marathon',
      'name': '運動マラソン',
      'description': '全員で運動習慣を1000回完了',
      'type': 'collective',
      'category': 'exercise',
      'target': 1000,
      'reward_crystals': {'gold': 50, 'green': 100},
      'reward_exp': 5000,
    },
    {
      'id': 'study_challenge',
      'name': '学習チャレンジ',
      'description': '全員で学習習慣を500時間達成',
      'type': 'collective',
      'category': 'study',
      'target': 500,
      'reward_crystals': {'gold': 30, 'blue': 200},
      'reward_exp': 3000,
    },
    {
      'id': 'perfect_week',
      'name': 'パーフェクトウィーク',
      'description': 'メンバーの80%が7日連続達成',
      'type': 'percentage',
      'category': 'streak',
      'target': 80,
      'reward_crystals': {'rainbow': 10},
      'reward_exp': 10000,
    },
    {
      'id': 'raid_masters',
      'name': 'レイドマスター',
      'description': '週間レイド総ダメージ100万',
      'type': 'collective',
      'category': 'raid',
      'target': 1000000,
      'reward_crystals': {'rainbow': 20, 'gold': 100},
      'reward_exp': 15000,
    },
    {
      'id': 'mentor_harmony',
      'name': 'メンターハーモニー',
      'description': 'メンター活動50回',
      'type': 'collective',
      'category': 'mentor',
      'target': 50,
      'reward_crystals': {'rainbow': 15},
      'reward_exp': 8000,
    },
  ];
  
  /// 現在の週のクエストを取得（自動生成）
  static Future<Map<String, dynamic>> getCurrentWeeklyQuest() async {
    try {
      final now = DateTime.now();
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      final weekEnd = weekStart.add(Duration(days: 6));
      final weekString = '${weekStart.year}-W${_getWeekNumber(weekStart)}';
      
      // 今週のクエストを取得
      var quest = await _supabase
          .from('guild_weekly_quests')
          .select()
          .eq('week_identifier', weekString)
          .eq('is_active', true)
          .maybeSingle();
      
      if (quest == null) {
        // 新規生成
        quest = await _generateWeeklyQuest(weekString, weekStart, weekEnd);
      }
      
      // 進捗情報を取得
      final progress = await _getQuestProgress(quest['id']);
      
      return {
        'id': quest['id'],
        'weekIdentifier': weekString,
        'questType': quest['quest_type'],
        'name': quest['name'],
        'description': quest['description'],
        'category': quest['category'],
        'target': quest['target'],
        'currentProgress': progress['current'] ?? 0,
        'progressPercentage': ((progress['current'] ?? 0) / quest['target'] * 100).round(),
        'participantCount': progress['participants'] ?? 0,
        'rewards': quest['rewards'],
        'startDate': DateTime.parse(quest['start_date']),
        'endDate': DateTime.parse(quest['end_date']),
        'daysRemaining': DateTime.parse(quest['end_date']).difference(now).inDays,
        'isCompleted': quest['is_completed'] ?? false,
      };
    } catch (e) {
      print('週間クエスト取得エラー: $e');
      throw e;
    }
  }
  
  /// 公開ギルドに自動参加
  static Future<Map<String, dynamic>> joinPublicGuild() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // 既存のギルド参加をチェック
      final existingMembership = await _supabase
          .from('guild_members')
          .select('guild_id')
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existingMembership != null) {
        return {
          'success': false,
          'message': '既にギルドに参加しています',
          'guildId': existingMembership['guild_id'],
        };
      }
      
      // 今週の公開ギルドを取得または作成
      final publicGuild = await _getOrCreatePublicGuild();
      
      // ギルドに参加
      await _supabase.from('guild_members').insert({
        'guild_id': publicGuild['id'],
        'user_id': userId,
        'role': 'member',
        'joined_at': DateTime.now().toIso8601String(),
        'contribution_points': 0,
        'is_active': true,
      });
      
      // ギルドのメンバー数を更新
      await _supabase.from('guilds').update({
        'member_count': (publicGuild['member_count'] ?? 0) + 1,
      }).eq('id', publicGuild['id']);
      
      return {
        'success': true,
        'guildId': publicGuild['id'],
        'guildName': publicGuild['name'],
        'memberCount': (publicGuild['member_count'] ?? 0) + 1,
        'message': '公開ギルド「${publicGuild['name']}」に参加しました！',
      };
    } catch (e) {
      print('公開ギルド参加エラー: $e');
      throw e;
    }
  }
  
  /// クエスト進捗を更新
  static Future<Map<String, dynamic>> updateQuestProgress({
    required String category,
    required int amount,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ユーザーのギルドを取得
      final memberData = await _supabase
          .from('guild_members')
          .select('guild_id')
          .eq('user_id', userId)
          .maybeSingle();
      
      if (memberData == null) {
        throw Exception('ギルドに参加していません');
      }
      
      final guildId = memberData['guild_id'];
      
      // 現在のクエストを取得
      final quest = await getCurrentWeeklyQuest();
      
      if (quest['category'] != category) {
        return {
          'success': false,
          'message': '現在のクエストカテゴリーと一致しません',
        };
      }
      
      // 進捗を記録
      await _supabase.from('guild_quest_progress').insert({
        'quest_id': quest['id'],
        'guild_id': guildId,
        'user_id': userId,
        'progress_amount': amount,
        'metadata': metadata,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // 全体進捗を更新
      final newProgress = await _updateOverallProgress(quest['id'], guildId);
      
      // クエスト完了チェック
      if (newProgress >= quest['target'] && !quest['isCompleted']) {
        await _completeQuest(quest['id'], guildId);
        return {
          'success': true,
          'completed': true,
          'progress': newProgress,
          'target': quest['target'],
          'message': 'クエスト完了！報酬が配布されました！',
          'rewards': quest['rewards'],
        };
      }
      
      return {
        'success': true,
        'completed': false,
        'progress': newProgress,
        'target': quest['target'],
        'percentage': (newProgress / quest['target'] * 100).round(),
        'contribution': amount,
      };
    } catch (e) {
      print('クエスト進捗更新エラー: $e');
      throw e;
    }
  }
  
  /// ギルド対抗戦を開始（月1回）
  static Future<Map<String, dynamic>> startGuildWar() async {
    try {
      final now = DateTime.now();
      final warStart = DateTime(now.year, now.month, 1); // 月初
      final warEnd = warStart.add(Duration(days: 7)); // 1週間
      
      // 既存の対抗戦をチェック
      final existingWar = await _supabase
          .from('guild_wars')
          .select()
          .gte('start_date', warStart.toIso8601String())
          .lte('start_date', warEnd.toIso8601String())
          .maybeSingle();
      
      if (existingWar != null) {
        return await getGuildWarStatus();
      }
      
      // 新規ギルド対抗戦を作成
      final warData = {
        'name': '${now.year}年${now.month}月 ギルド対抗戦',
        'start_date': warStart.toIso8601String(),
        'end_date': warEnd.toIso8601String(),
        'is_active': true,
        'reward_pool': {
          'first': {'crystals': {'rainbow': 100}, 'title': 'war_champion'},
          'second': {'crystals': {'rainbow': 50, 'gold': 100}},
          'third': {'crystals': {'gold': 200}},
          'participation': {'crystals': {'green': 50}},
        },
        'created_at': DateTime.now().toIso8601String(),
      };
      
      final war = await _supabase
          .from('guild_wars')
          .insert(warData)
          .select()
          .single();
      
      // 参加ギルドを登録
      await _registerGuildsForWar(war['id']);
      
      return {
        'success': true,
        'warId': war['id'],
        'name': war['name'],
        'startDate': warStart,
        'endDate': warEnd,
        'message': 'ギルド対抗戦が開始されました！',
      };
    } catch (e) {
      print('ギルド対抗戦開始エラー: $e');
      throw e;
    }
  }
  
  /// ギルド対抗戦の状況を取得
  static Future<Map<String, dynamic>> getGuildWarStatus() async {
    try {
      // アクティブな対抗戦を取得
      final war = await _supabase
          .from('guild_wars')
          .select()
          .eq('is_active', true)
          .maybeSingle();
      
      if (war == null) {
        return {
          'active': false,
          'message': '現在ギルド対抗戦は開催されていません',
        };
      }
      
      // ランキングを取得
      final rankings = await _supabase
          .from('guild_war_rankings')
          .select('''
            *,
            guild:guilds(id, name, emblem_url)
          ''')
          .eq('war_id', war['id'])
          .order('total_points', ascending: false)
          .limit(100);
      
      // ランキングデータを整形
      List<Map<String, dynamic>> leaderboard = [];
      for (int i = 0; i < rankings.length; i++) {
        final entry = rankings[i];
        leaderboard.add({
          'rank': i + 1,
          'guildId': entry['guild_id'],
          'guildName': entry['guild']?['name'] ?? 'Unknown',
          'guildEmblem': entry['guild']?['emblem_url'],
          'totalPoints': entry['total_points'] ?? 0,
          'memberContribution': entry['member_contribution'] ?? 0,
          'questCompletion': entry['quest_completion'] ?? 0,
          'raidDamage': entry['raid_damage'] ?? 0,
        });
      }
      
      final endDate = DateTime.parse(war['end_date']);
      final now = DateTime.now();
      
      return {
        'active': true,
        'warId': war['id'],
        'name': war['name'],
        'startDate': DateTime.parse(war['start_date']),
        'endDate': endDate,
        'daysRemaining': endDate.difference(now).inDays,
        'leaderboard': leaderboard,
        'rewardPool': war['reward_pool'],
      };
    } catch (e) {
      print('ギルド対抗戦状況取得エラー: $e');
      throw e;
    }
  }
  
  /// カスタムクエスト作成（プレミアムギルド機能）
  static Future<Map<String, dynamic>> createCustomQuest({
    required String guildId,
    required String name,
    required String description,
    required String category,
    required int target,
    required Map<String, dynamic> rewards,
    int durationDays = 7,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ギルドリーダーかチェック
      final member = await _supabase
          .from('guild_members')
          .select('role')
          .eq('guild_id', guildId)
          .eq('user_id', userId)
          .single();
      
      if (member['role'] != 'leader' && member['role'] != 'officer') {
        throw Exception('カスタムクエストを作成する権限がありません');
      }
      
      // ギルドがプレミアムかチェック
      final guild = await _supabase
          .from('guilds')
          .select('is_premium')
          .eq('id', guildId)
          .single();
      
      if (!(guild['is_premium'] ?? false)) {
        throw Exception('カスタムクエストはプレミアムギルドのみ利用可能です');
      }
      
      final now = DateTime.now();
      final endDate = now.add(Duration(days: durationDays));
      
      // カスタムクエストを作成
      final questData = {
        'guild_id': guildId,
        'created_by': userId,
        'name': name,
        'description': description,
        'category': category,
        'target': target,
        'rewards': rewards,
        'quest_type': 'custom',
        'start_date': now.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'is_active': true,
        'created_at': now.toIso8601String(),
      };
      
      final quest = await _supabase
          .from('guild_custom_quests')
          .insert(questData)
          .select()
          .single();
      
      // ギルドメンバーに通知
      await _notifyGuildMembers(guildId, 'custom_quest_created', {
        'questName': name,
        'description': description,
      });
      
      return {
        'success': true,
        'questId': quest['id'],
        'name': name,
        'target': target,
        'endDate': endDate,
        'message': 'カスタムクエストを作成しました！',
      };
    } catch (e) {
      print('カスタムクエスト作成エラー: $e');
      throw e;
    }
  }
  
  /// ギルドプレミアムにアップグレード（月額300円）
  static Future<Map<String, dynamic>> upgradeGuildToPremium(String guildId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ギルドリーダーかチェック
      final member = await _supabase
          .from('guild_members')
          .select('role')
          .eq('guild_id', guildId)
          .eq('user_id', userId)
          .single();
      
      if (member['role'] != 'leader') {
        throw Exception('ギルドリーダーのみアップグレード可能です');
      }
      
      // プレミアムにアップグレード
      await _supabase.from('guilds').update({
        'is_premium': true,
        'premium_features': {
          'custom_quests': true,
          'increased_capacity': true, // メンバー上限2倍
          'exclusive_emblems': true,
          'priority_matching': true,
          'advanced_statistics': true,
          'custom_ranks': true,
        },
        'max_members': 100, // 通常50→100
        'premium_started_at': DateTime.now().toIso8601String(),
      }).eq('id', guildId);
      
      // 特別エンブレムを付与
      await _grantPremiumEmblems(guildId);
      
      return {
        'success': true,
        'features': {
          'customQuests': true,
          'maxMembers': 100,
          'exclusiveEmblems': true,
          'advancedStats': true,
        },
        'message': 'ギルドがプレミアムにアップグレードされました！',
      };
    } catch (e) {
      print('ギルドプレミアムアップグレードエラー: $e');
      throw e;
    }
  }
  
  // === プライベートメソッド ===
  
  static Future<Map<String, dynamic>> _generateWeeklyQuest(
    String weekIdentifier,
    DateTime startDate,
    DateTime endDate,
  ) async {
    // ランダムにクエストを選択
    final random = Random();
    final template = questTemplates[random.nextInt(questTemplates.length)];
    
    final questData = {
      'week_identifier': weekIdentifier,
      'quest_type': 'public',
      'name': template['name'],
      'description': template['description'],
      'category': template['category'],
      'target': template['target'],
      'rewards': {
        'crystals': template['reward_crystals'],
        'exp': template['reward_exp'],
      },
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_active': true,
      'is_completed': false,
      'created_at': DateTime.now().toIso8601String(),
    };
    
    return await _supabase
        .from('guild_weekly_quests')
        .insert(questData)
        .select()
        .single();
  }
  
  static Future<Map<String, dynamic>> _getQuestProgress(String questId) async {
    final progress = await _supabase
        .from('guild_quest_progress')
        .select('progress_amount, user_id')
        .eq('quest_id', questId);
    
    int total = 0;
    Set<String> participants = {};
    
    for (var p in progress) {
      total += (p['progress_amount'] as int) ?? 0;
      participants.add(p['user_id']);
    }
    
    return {
      'current': total,
      'participants': participants.length,
    };
  }
  
  static Future<Map<String, dynamic>> _getOrCreatePublicGuild() async {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekIdentifier = '${weekStart.year}-W${_getWeekNumber(weekStart)}';
    
    // 今週の公開ギルドを取得
    var guild = await _supabase
        .from('guilds')
        .select()
        .eq('is_public', true)
        .eq('week_identifier', weekIdentifier)
        .maybeSingle();
    
    if (guild == null) {
      // 新規作成
      final guildData = {
        'name': '公開ギルド Week ${_getWeekNumber(weekStart)}',
        'description': '週替りの自動マッチングギルドです',
        'is_public': true,
        'is_premium': false,
        'week_identifier': weekIdentifier,
        'max_members': 50,
        'member_count': 0,
        'total_contribution': 0,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      guild = await _supabase
          .from('guilds')
          .insert(guildData)
          .select()
          .single();
    }
    
    return guild;
  }
  
  static int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysSinceFirstDay = date.difference(firstDayOfYear).inDays;
    return ((daysSinceFirstDay + firstDayOfYear.weekday - 1) / 7).ceil();
  }
  
  static Future<int> _updateOverallProgress(String questId, String guildId) async {
    final progress = await _supabase
        .from('guild_quest_progress')
        .select('progress_amount')
        .eq('quest_id', questId)
        .eq('guild_id', guildId);
    
    int total = 0;
    for (var p in progress) {
      total += (p['progress_amount'] as int) ?? 0;
    }
    
    // クエストの進捗を更新
    await _supabase.from('guild_weekly_quests').update({
      'current_progress': total,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', questId);
    
    return total;
  }
  
  static Future<void> _completeQuest(String questId, String guildId) async {
    // クエストを完了状態に
    await _supabase.from('guild_weekly_quests').update({
      'is_completed': true,
      'completed_at': DateTime.now().toIso8601String(),
    }).eq('id', questId);
    
    // 報酬を配布
    final quest = await _supabase
        .from('guild_weekly_quests')
        .select('rewards')
        .eq('id', questId)
        .single();
    
    final rewards = quest['rewards'];
    
    // ギルドメンバー全員に報酬を配布
    final members = await _supabase
        .from('guild_members')
        .select('user_id')
        .eq('guild_id', guildId)
        .eq('is_active', true);
    
    for (var member in members) {
      await _distributeRewards(member['user_id'], rewards);
    }
    
    // ギルドポイントを加算
    await _supabase.from('guilds').update({
      'total_contribution': Supabase.instance.client.from('guilds')
          .select('total_contribution')
          .eq('id', guildId)
          .then((value) => value[0]['total_contribution'] + (rewards['exp'] ?? 0)),
    }).eq('id', guildId);
  }
  
  static Future<void> _distributeRewards(String userId, Map<String, dynamic> rewards) async {
    // クリスタル報酬
    if (rewards['crystals'] != null) {
      for (var entry in rewards['crystals'].entries) {
        await _supabase.rpc('add_crystals', params: {
          'p_user_id': userId,
          'p_crystal_type': entry.key,
          'p_amount': entry.value,
          'p_reason': 'guild_quest_completion',
        });
      }
    }
    
    // 経験値報酬
    if (rewards['exp'] != null) {
      await _supabase.rpc('add_experience', params: {
        'p_user_id': userId,
        'p_amount': rewards['exp'],
        'p_reason': 'guild_quest',
      });
    }
  }
  
  static Future<void> _registerGuildsForWar(String warId) async {
    // アクティブなギルドを取得
    final guilds = await _supabase
        .from('guilds')
        .select('id')
        .eq('is_active', true)
        .gte('member_count', 5); // 最低5人
    
    for (var guild in guilds) {
      await _supabase.from('guild_war_rankings').insert({
        'war_id': warId,
        'guild_id': guild['id'],
        'total_points': 0,
        'member_contribution': 0,
        'quest_completion': 0,
        'raid_damage': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }
  
  static Future<void> _notifyGuildMembers(
    String guildId,
    String type,
    Map<String, dynamic> data,
  ) async {
    final members = await _supabase
        .from('guild_members')
        .select('user_id')
        .eq('guild_id', guildId)
        .eq('is_active', true);
    
    for (var member in members) {
      await _supabase.from('notifications').insert({
        'user_id': member['user_id'],
        'type': 'guild_$type',
        'title': _getNotificationTitle(type),
        'message': _getNotificationMessage(type, data),
        'metadata': data,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }
  
  static String _getNotificationTitle(String type) {
    switch (type) {
      case 'custom_quest_created':
        return '新しいカスタムクエスト';
      case 'quest_completed':
        return 'クエスト完了！';
      case 'war_started':
        return 'ギルド対抗戦開始';
      default:
        return 'ギルド通知';
    }
  }
  
  static String _getNotificationMessage(String type, Map<String, dynamic> data) {
    switch (type) {
      case 'custom_quest_created':
        return '「${data['questName']}」が作成されました';
      case 'quest_completed':
        return 'ギルドクエストを完了しました！報酬を受け取りましょう';
      case 'war_started':
        return 'ギルド対抗戦が始まりました！貢献して勝利を目指そう';
      default:
        return '';
    }
  }
  
  static Future<void> _grantPremiumEmblems(String guildId) async {
    final premiumEmblems = [
      'premium_emblem_dragon',
      'premium_emblem_phoenix',
      'premium_emblem_unicorn',
      'premium_emblem_griffin',
    ];
    
    for (var emblem in premiumEmblems) {
      await _supabase.from('guild_unlocked_items').insert({
        'guild_id': guildId,
        'item_type': 'emblem',
        'item_id': emblem,
        'unlocked_at': DateTime.now().toIso8601String(),
      });
    }
  }
  
  /// 定期的な処理を開始
  static void startPeriodicTasks() {
    // 週替りクエストローテーション（毎週月曜日）
    _questRotationTimer?.cancel();
    _questRotationTimer = Timer.periodic(
      Duration(days: 7),
      (timer) async {
        final now = DateTime.now();
        if (now.weekday == DateTime.monday) {
          // 新しい週のクエストを生成
          await getCurrentWeeklyQuest();
        }
      },
    );
    
    // ギルド対抗戦チェック（毎月1日）
    _guildWarTimer?.cancel();
    _guildWarTimer = Timer.periodic(
      Duration(days: 1),
      (timer) async {
        final now = DateTime.now();
        if (now.day == 1) {
          await startGuildWar();
        }
      },
    );
  }
  
  /// タイマーを停止
  static void stopPeriodicTasks() {
    _questRotationTimer?.cancel();
    _guildWarTimer?.cancel();
    _questRotationTimer = null;
    _guildWarTimer = null;
  }
}