import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  // 環境変数から読み込む
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  // Supabaseクライアントを初期化
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== Supabase接続テスト ===\n');
    print('URL: $supabaseUrl\n');
    
    // 1. データベースバージョンを確認
    print('1. データベースバージョンの確認:');
    try {
      final versionResult = await supabase.rpc('version');
      print('  PostgreSQL version: $versionResult');
    } catch (e) {
      print('  バージョン確認失敗（RPCが利用できない可能性があります）');
    }
    
    // 2. publicスキーマのテーブル一覧を表示
    print('\n2. publicスキーマのテーブル一覧:');
    
    // 既知のテーブルを確認
    final tables = [
      'users',
      'posts',
      'characters',
      'habits',
      'habit_completions',
      'crystals',
      'user_crystals',
      'gacha_pools',
      'gacha_items',
      'user_gacha_items',
      'guilds',
      'guild_members',
      'raids',
      'raid_participants',
      'subscriptions',
      'messages',
      'channels',
    ];
    
    var existingTables = <String>[];
    var missingTables = <String>[];
    
    for (final table in tables) {
      try {
        final result = await supabase
            .from(table)
            .select()
            .limit(1);
        print('  ✓ $table');
        existingTables.add(table);
      } catch (e) {
        if (e.toString().contains('relation') && e.toString().contains('does not exist')) {
          missingTables.add(table);
          print('  ✗ $table (存在しません)');
        } else {
          print('  ? $table (エラー: ${e.toString().split('\n').first})');
        }
      }
    }
    
    // 3. 必要なテーブルが存在しない場合
    if (missingTables.contains('users') || missingTables.contains('posts')) {
      print('\n3. 基本テーブル(users, posts)が存在しないため、作成が必要です。');
      print('\nSupabaseダッシュボードで以下のSQLを実行してください:');
      print('''
-- usersテーブルの作成
CREATE TABLE IF NOT EXISTS users (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(255),
  created_at TIMESTAMP DEFAULT NOW()
);

-- postsテーブルの作成
CREATE TABLE IF NOT EXISTS posts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  content TEXT,
  user_id UUID REFERENCES users(id),
  created_at TIMESTAMP DEFAULT NOW()
);
''');
      print('\nダッシュボードURL: https://supabase.com/dashboard/project/balvsjizjdqemriufqog/editor');
    } else {
      print('\n3. 基本テーブル(users, posts)は既に存在します。');
    }
    
    print('\n=== テスト完了 ===');
    print('存在するテーブル数: ${existingTables.length}');
    print('存在しないテーブル数: ${missingTables.length}');
    
  } catch (e) {
    print('エラーが発生しました: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}