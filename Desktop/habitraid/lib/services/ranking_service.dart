import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ranking.dart';
import '../main.dart';

class RankingService {
  static final _supabase = supabase;

  // 総合ポイントランキングを取得
  static Future<List<RankingEntry>> getTotalPointsRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_total_points')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => RankingEntry.fromJson(data))
          .toList();
    } catch (e) {
      print('総合ランキング取得エラー: $e');
      return [];
    }
  }

  // 週間ランキングを取得
  static Future<List<RankingEntry>> getWeeklyRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_weekly')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => WeeklyRanking.fromJson(data).toRankingEntry())
          .toList();
    } catch (e) {
      print('週間ランキング取得エラー: $e');
      return [];
    }
  }

  // 月間ランキングを取得
  static Future<List<RankingEntry>> getMonthlyRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_monthly')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => MonthlyRanking.fromJson(data).toRankingEntry())
          .toList();
    } catch (e) {
      print('月間ランキング取得エラー: $e');
      return [];
    }
  }

  // レイドダメージランキングを取得
  static Future<List<RankingEntry>> getRaidDamageRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_raid_damage')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => RankingEntry.fromJson(data))
          .toList();
    } catch (e) {
      print('レイドランキング取得エラー: $e');
      return [];
    }
  }

  // ギルドランキングを取得
  static Future<List<GuildRanking>> getGuildRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_guilds')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => GuildRanking.fromJson(data))
          .toList();
    } catch (e) {
      print('ギルドランキング取得エラー: $e');
      return [];
    }
  }

  // ストリークランキングを取得
  static Future<List<RankingEntry>> getStreakRanking({int limit = 50}) async {
    try {
      final response = await _supabase
          .from('ranking_streaks')
          .select()
          .limit(limit);

      return (response as List)
          .map((data) => RankingEntry.fromJson(data))
          .toList();
    } catch (e) {
      print('ストリークランキング取得エラー: $e');
      return [];
    }
  }

  // 自分のランキングを取得
  static Future<RankingEntry?> getMyRanking(String rankingType) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      String viewName;
      switch (rankingType) {
        case 'weekly':
          viewName = 'ranking_weekly';
          break;
        case 'monthly':
          viewName = 'ranking_monthly';
          break;
        case 'raid':
          viewName = 'ranking_raid_damage';
          break;
        case 'streak':
          viewName = 'ranking_streaks';
          break;
        case 'total':
        default:
          viewName = 'ranking_total_points';
      }

      final response = await _supabase
          .from(viewName)
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) return null;

      if (rankingType == 'weekly') {
        return WeeklyRanking.fromJson(response).toRankingEntry();
      } else if (rankingType == 'monthly') {
        return MonthlyRanking.fromJson(response).toRankingEntry();
      } else {
        return RankingEntry.fromJson(response);
      }
    } catch (e) {
      print('自分のランキング取得エラー: $e');
      return null;
    }
  }

  // 自分のギルドのランキングを取得
  static Future<GuildRanking?> getMyGuildRanking() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      // まず自分が所属するギルドを取得
      final memberResponse = await _supabase
          .from('guild_members')
          .select('guild_id')
          .eq('user_id', userId)
          .maybeSingle();

      if (memberResponse == null) return null;

      final guildId = memberResponse['guild_id'];

      // ギルドのランキング情報を取得
      final response = await _supabase
          .from('ranking_guilds')
          .select()
          .eq('id', guildId)
          .maybeSingle();

      if (response == null) return null;

      return GuildRanking.fromJson(response);
    } catch (e) {
      print('自分のギルドランキング取得エラー: $e');
      return null;
    }
  }

  // ランキング更新をトリガー（管理者用）
  static Future<bool> updateRankings() async {
    try {
      // 週間ランキングを更新
      await _supabase.rpc('update_weekly_ranking');
      
      // 月間ランキングを更新
      await _supabase.rpc('update_monthly_ranking');
      
      return true;
    } catch (e) {
      print('ランキング更新エラー: $e');
      return false;
    }
  }

  // 特定期間のランキングを取得
  static Future<List<RankingEntry>> getRankingByPeriod({
    required DateTime startDate,
    required DateTime endDate,
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('habit_logs')
          .select('''
            user_id,
            users!inner(username, level, avatar_url),
            points
          ''')
          .gte('completed_at', startDate.toIso8601String())
          .lt('completed_at', endDate.toIso8601String());

      // データを集計
      final Map<String, Map<String, dynamic>> userPoints = {};
      
      for (final log in response as List) {
        final userId = log['user_id'];
        final userData = log['users'];
        final points = log['points'] ?? 0;
        
        if (userPoints.containsKey(userId)) {
          userPoints[userId]!['total_points'] += points;
          userPoints[userId]!['habits_completed'] += 1;
        } else {
          userPoints[userId] = {
            'id': userId,
            'username': userData['username'],
            'level': userData['level'],
            'avatar_url': userData['avatar_url'],
            'total_points': points,
            'habits_completed': 1,
          };
        }
      }
      
      // ソートしてランク付け
      final sortedList = userPoints.values.toList()
        ..sort((a, b) => b['total_points'].compareTo(a['total_points']));
      
      for (int i = 0; i < sortedList.length && i < limit; i++) {
        sortedList[i]['rank'] = i + 1;
      }
      
      return sortedList
          .take(limit)
          .map((data) => RankingEntry.fromJson(data))
          .toList();
    } catch (e) {
      print('期間ランキング取得エラー: $e');
      return [];
    }
  }

  // ランキング上位者への報酬配布（管理者用）
  static Future<bool> distributeRankingRewards({
    required String periodType, // 'weekly', 'monthly'
    required Map<int, Map<String, int>> rewards, // {rank: {crystals: amount}}
  }) async {
    try {
      String viewName;
      switch (periodType) {
        case 'weekly':
          viewName = 'ranking_weekly';
          break;
        case 'monthly':
          viewName = 'ranking_monthly';
          break;
        default:
          return false;
      }

      // ランキング上位者を取得
      final response = await _supabase
          .from(viewName)
          .select('id, rank')
          .lte('rank', rewards.keys.reduce((a, b) => a > b ? a : b));

      for (final user in response as List) {
        final rank = user['rank'];
        final userId = user['id'];
        
        if (rewards.containsKey(rank)) {
          final reward = rewards[rank]!;
          
          // 結晶を付与
          if (reward.containsKey('blue_crystals')) {
            await _supabase
                .from('crystals')
                .update({
                  'blue_crystals': reward['blue_crystals'],
                })
                .eq('user_id', userId);
          }
          
          // 他の報酬も同様に処理
        }
      }
      
      return true;
    } catch (e) {
      print('報酬配布エラー: $e');
      return false;
    }
  }
}