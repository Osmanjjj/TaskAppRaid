import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/achievement.dart';

class AchievementService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // アチーブメント一覧を取得
  Future<List<Achievement>> getAchievements({String? category}) async {
    try {
      var query = _supabase
          .from('achievements')
          .select()
          .order('sort_order');

      if (category != null) {
        query = query.eq('category', category);
      }

      final response = await query;
      return response.map<Achievement>((json) => Achievement.fromJson(json)).toList();
    } catch (e) {
      throw Exception('アチーブメントの取得に失敗しました: $e');
    }
  }

  // ユーザーのアチーブメント進捗を取得
  Future<List<UserAchievement>> getUserAchievements() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');

      final response = await _supabase
          .from('user_achievements')
          .select('*, achievement:achievements(*)')
          .eq('user_id', userId)
          .order('updated_at', ascending: false);

      return response.map<UserAchievement>((json) => UserAchievement.fromJson(json)).toList();
    } catch (e) {
      throw Exception('アチーブメント進捗の取得に失敗しました: $e');
    }
  }

  // 特定のアチーブメントの進捗を取得
  Future<UserAchievement?> getUserAchievementProgress(String achievementId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('user_achievements')
          .select('*, achievement:achievements(*)')
          .eq('user_id', userId)
          .eq('achievement_id', achievementId)
          .maybeSingle();

      if (response == null) return null;
      return UserAchievement.fromJson(response);
    } catch (e) {
      print('アチーブメント進捗取得エラー: $e');
      return null;
    }
  }

  // アチーブメント進捗を更新
  Future<Map<String, dynamic>> updateAchievementProgress(
    String achievementName,
    {int increment = 1}
  ) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');

      final response = await _supabase
          .rpc('update_achievement_progress', params: {
            'p_user_id': userId,
            'p_achievement_name': achievementName,
            'p_increment': increment
          });

      return Map<String, dynamic>.from(response);
    } catch (e) {
      throw Exception('アチーブメント進捗の更新に失敗しました: $e');
    }
  }

  // 達成済みアチーブメントを取得
  Future<List<UserAchievement>> getCompletedAchievements() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _supabase
          .from('user_achievements')
          .select('*, achievement:achievements(*)')
          .eq('user_id', userId)
          .not('completed_at', 'is', null)
          .order('completed_at', ascending: false);

      return response.map<UserAchievement>((json) => UserAchievement.fromJson(json)).toList();
    } catch (e) {
      print('達成済みアチーブメント取得エラー: $e');
      return [];
    }
  }

  // アチーブメント統計を取得
  Future<Map<String, dynamic>> getAchievementStats() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return {'total': 0, 'completed': 0, 'percentage': 0};

      // 全アチーブメント数
      final totalResponse = await _supabase
          .from('achievements')
          .select('id')
          .eq('is_hidden', false);
      final total = totalResponse.length;

      // 達成済みアチーブメント数
      final completedResponse = await _supabase
          .from('user_achievements')
          .select('id')
          .eq('user_id', userId)
          .not('completed_at', 'is', null);
      final completed = completedResponse.length;

      // 達成率
      final percentage = total > 0 ? (completed / total * 100).round() : 0;

      return {
        'total': total,
        'completed': completed,
        'percentage': percentage,
      };
    } catch (e) {
      print('アチーブメント統計取得エラー: $e');
      return {'total': 0, 'completed': 0, 'percentage': 0};
    }
  }

  // カテゴリー別のアチーブメント進捗を取得
  Future<Map<String, List<UserAchievement>>> getAchievementsByCategory() async {
    try {
      final achievements = await getUserAchievements();
      final Map<String, List<UserAchievement>> categorized = {};

      for (final achievement in achievements) {
        final category = achievement.achievement?.category ?? 'other';
        if (!categorized.containsKey(category)) {
          categorized[category] = [];
        }
        categorized[category]!.add(achievement);
      }

      return categorized;
    } catch (e) {
      print('カテゴリー別アチーブメント取得エラー: $e');
      return {};
    }
  }
}