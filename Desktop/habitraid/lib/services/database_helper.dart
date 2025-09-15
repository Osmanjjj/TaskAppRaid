import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseHelper {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // データベースの初期化と必要なテーブルの確認
  static Future<void> initializeDatabase() async {
    try {
      print('データベース初期化開始...');
      
      // ユーザーがログインしているか確認
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('ユーザーがログインしていません');
        return;
      }

      // クリスタルテーブルの初期化
      await _ensureUserCrystals(user.id);
      
      // ユーザープロファイルの確認
      await _ensureUserProfile(user.id);
      
      print('データベース初期化完了');
    } catch (e) {
      print('データベース初期化エラー: $e');
    }
  }

  // ユーザーのクリスタルレコードを確保
  static Future<void> _ensureUserCrystals(String userId) async {
    try {
      // クリスタルレコードが存在するか確認
      final existing = await _supabase
          .from('crystals')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (existing == null) {
        // 存在しない場合は作成
        print('クリスタルレコードを作成中...');
        await _supabase.from('crystals').insert({
          'user_id': userId,
          'blue_crystals': 100,
          'green_crystals': 50,
          'gold_crystals': 10,
          'rainbow_crystals': 5,
        });
        print('クリスタルレコード作成完了');
      }
    } catch (e) {
      print('クリスタルレコード確認エラー: $e');
      
      // テーブルが存在しない可能性がある場合
      if (e.toString().contains('relation') && e.toString().contains('does not exist')) {
        print('クリスタルテーブルが存在しません。管理者に連絡してください。');
      }
    }
  }

  // ユーザープロファイルを確保
  static Future<void> _ensureUserProfile(String userId) async {
    try {
      // ユーザーレコードが存在するか確認
      final existing = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (existing == null) {
        // 存在しない場合は作成
        print('ユーザープロファイルを作成中...');
        final user = _supabase.auth.currentUser;
        await _supabase.from('users').insert({
          'id': userId,
          'email': user?.email ?? 'unknown@example.com',
          'username': user?.email?.split('@')[0] ?? 'User',
          'total_points': 0,
          'experience': 0,
          'level': 1,
        });
        print('ユーザープロファイル作成完了');
      } else {
        // カラムが不足している場合の対処
        if (existing['total_points'] == null || 
            existing['experience'] == null || 
            existing['level'] == null) {
          await _supabase
              .from('users')
              .update({
                'total_points': existing['total_points'] ?? 0,
                'experience': existing['experience'] ?? 0,
                'level': existing['level'] ?? 1,
              })
              .eq('id', userId);
          print('ユーザープロファイル更新完了');
        }
      }
    } catch (e) {
      print('ユーザープロファイル確認エラー: $e');
    }
  }

  // スターターキャラクターを付与
  static Future<void> ensureStarterCharacter(String userId) async {
    try {
      // キャラクターを持っているか確認
      final existing = await _supabase
          .from('user_characters')
          .select()
          .eq('user_id', userId)
          .limit(1);

      if (existing.isEmpty) {
        // スターターキャラクターを取得
        final starterCharacter = await _supabase
            .from('characters')
            .select()
            .eq('name', '見習い戦士')
            .maybeSingle();

        if (starterCharacter != null) {
          // スターターキャラクターを付与
          await _supabase.from('user_characters').insert({
            'user_id': userId,
            'character_id': starterCharacter['id'],
            'level': 1,
            'experience': 0,
            'is_main': true,
          });
          print('スターターキャラクター付与完了');
        }
      }
    } catch (e) {
      print('スターターキャラクター確認エラー: $e');
    }
  }

  // データベースの健全性チェック
  static Future<Map<String, bool>> checkDatabaseHealth() async {
    final Map<String, bool> health = {};
    
    // 各テーブルの存在を確認
    final tables = [
      'users',
      'habits',
      'habit_logs',
      'habit_streaks',
      'crystals',
      'characters',
      'user_characters',
      'gacha_pools',
      'achievements',
      'user_achievements',
    ];

    for (final table in tables) {
      try {
        await _supabase.from(table).select().limit(1);
        health[table] = true;
      } catch (e) {
        health[table] = false;
        print('テーブル $table が存在しません: $e');
      }
    }

    return health;
  }
}