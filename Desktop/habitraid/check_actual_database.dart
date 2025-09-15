import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== 実際のSupabaseデータベースの確認 ===\n');
    
    // 実際に存在するテーブルのリストを取得
    print('1. 実際に存在するテーブル:\n');
    
    // 想定されるテーブルのリスト
    final potentialTables = [
      // ユーザー関連
      'users', 'friendships', 'supports',
      // 習慣関連
      'habits', 'habit_categories', 'habit_logs', 'habit_completions',
      // キャラクター関連
      'characters', 'user_characters',
      // クリスタル関連
      'crystals', 'crystal_logs', 'user_crystals',
      // ガチャ関連
      'gacha_pools', 'gacha_pool_items', 'gacha_items', 'gacha_history', 'user_gacha_items',
      // ギルド関連
      'guilds', 'guild_members', 'guild_quests', 'guild_chat',
      // レイド関連
      'raid_bosses', 'raid_battles', 'battle_participants', 'battle_logs', 'raids', 'raid_participants',
      // チャット関連
      'channels', 'messages', 'message_reactions', 'message_read_receipts', 'user_presence',
      // 課金関連
      'subscriptions', 'subscription_plans', 'user_subscriptions',
      // その他
      'rankings', 'posts'
    ];
    
    var existingTables = <String, int>{};
    
    for (final table in potentialTables) {
      try {
        // まずテーブルの存在を確認
        final result = await supabase
            .from(table)
            .select()
            .limit(1);
        
        // 行数を取得（別クエリで）
        int count = 0;
        try {
          final countResult = await supabase
              .from(table)
              .select('*');
          count = countResult.length;
        } catch (e) {
          // カウント取得に失敗した場合は0
        }
        
        existingTables[table] = count;
        print('  ✓ $table (${count}行)');
      } catch (e) {
        // テーブルが存在しない場合はスキップ
      }
    }
    
    print('\n2. テーブルの詳細情報:\n');
    
    // 各テーブルのスキーマ情報を取得
    for (final table in existingTables.keys) {
      try {
        print('【$table】');
        
        // サンプルデータを1件取得してカラムを確認
        final sample = await supabase
            .from(table)
            .select()
            .limit(1);
        
        if (sample.isNotEmpty) {
          final firstRow = sample.first as Map<String, dynamic>;
          print('  カラム: ${firstRow.keys.join(', ')}');
        } else if (existingTables[table] == 0) {
          // データがない場合はテーブル構造だけ確認
          print('  (データなし - テーブルは存在するが空)');
        }
        
        print('  行数: ${existingTables[table]}行');
        print('');
      } catch (e) {
        print('  エラー: $e\n');
      }
    }
    
    print('\n3. サマリー:');
    print('  存在するテーブル数: ${existingTables.length}');
    print('  総行数: ${existingTables.values.fold(0, (sum, count) => sum + count)}行');
    
    // テーブルをカテゴリー別に分類
    print('\n4. カテゴリー別テーブル:');
    
    final userTables = existingTables.keys.where((t) => 
      t.contains('user') || t == 'friendships' || t == 'supports').toList();
    if (userTables.isNotEmpty) {
      print('  ユーザー関連: ${userTables.join(', ')}');
    }
    
    final habitTables = existingTables.keys.where((t) => 
      t.contains('habit')).toList();
    if (habitTables.isNotEmpty) {
      print('  習慣関連: ${habitTables.join(', ')}');
    }
    
    final gameTables = existingTables.keys.where((t) => 
      t.contains('character') || t.contains('crystal') || 
      t.contains('gacha') || t.contains('raid') || t.contains('battle')).toList();
    if (gameTables.isNotEmpty) {
      print('  ゲーム関連: ${gameTables.join(', ')}');
    }
    
    final guildTables = existingTables.keys.where((t) => 
      t.contains('guild')).toList();
    if (guildTables.isNotEmpty) {
      print('  ギルド関連: ${guildTables.join(', ')}');
    }
    
    final chatTables = existingTables.keys.where((t) => 
      t.contains('message') || t.contains('channel')).toList();
    if (chatTables.isNotEmpty) {
      print('  チャット関連: ${chatTables.join(', ')}');
    }
    
  } catch (e) {
    print('エラーが発生しました: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}