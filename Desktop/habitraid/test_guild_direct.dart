import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';

void main() async {
  // Supabase初期化
  await Supabase.initialize(
    url: 'https://balvsjizjdqemriufqog.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA',
  );

  final supabase = Supabase.instance.client;
  
  print('=== ギルドテスト開始 ===');
  
  try {
    // 1. 現在のユーザーを確認
    final user = supabase.auth.currentUser;
    print('現在のユーザー: ${user?.id ?? "ログインしていません"}');
    
    if (user == null) {
      print('エラー: ユーザーがログインしていません');
      return;
    }
    
    // 2. ギルドテーブルの存在確認
    print('\n--- ギルドテーブル確認 ---');
    try {
      final guilds = await supabase
          .from('guilds')
          .select()
          .limit(1);
      print('✓ guildsテーブル: アクセス可能');
    } catch (e) {
      print('✗ guildsテーブル: $e');
    }
    
    // 3. guild_membersテーブルの存在確認
    try {
      final members = await supabase
          .from('guild_members')
          .select()
          .limit(1);
      print('✓ guild_membersテーブル: アクセス可能');
    } catch (e) {
      print('✗ guild_membersテーブル: $e');
    }
    
    // 4. ギルド作成テスト（簡易版）
    print('\n--- ギルド作成テスト ---');
    final testGuildName = 'テストギルド_${DateTime.now().millisecondsSinceEpoch}';
    
    try {
      // leader_id無しでギルド作成を試みる
      print('leader_id無しでギルド作成を試行...');
      final guild1 = await supabase
          .from('guilds')
          .insert({
            'name': testGuildName,
            'description': 'テスト用ギルド（leader_id無し）',
            'member_count': 1,
          })
          .select()
          .single();
      print('✓ ギルド作成成功（leader_id無し）: ${guild1['id']}');
      
      // 作成したギルドを削除
      await supabase
          .from('guilds')
          .delete()
          .eq('id', guild1['id']);
      print('  → テストギルドを削除しました');
    } catch (e) {
      print('✗ ギルド作成失敗（leader_id無し）: $e');
    }
    
    // 5. leader_id付きでギルド作成テスト
    try {
      print('\nleader_id付きでギルド作成を試行...');
      final guild2 = await supabase
          .from('guilds')
          .insert({
            'name': '${testGuildName}_2',
            'description': 'テスト用ギルド（leader_id付き）',
            'leader_id': user.id,
            'member_count': 1,
          })
          .select()
          .single();
      print('✓ ギルド作成成功（leader_id付き）: ${guild2['id']}');
      
      // guild_memberとして追加
      await supabase
          .from('guild_members')
          .insert({
            'guild_id': guild2['id'],
            'user_id': user.id,
            'role': 'leader',
          });
      print('✓ guild_memberとして追加成功');
      
      // 作成したギルドを削除
      await supabase
          .from('guilds')
          .delete()
          .eq('id', guild2['id']);
      print('  → テストギルドを削除しました');
    } catch (e) {
      print('✗ ギルド作成失敗（leader_id付き）: $e');
      print('  エラー詳細: ${e.toString()}');
      
      if (e.toString().contains('violates foreign key constraint')) {
        print('\n⚠️ 外部キー制約エラーが発生しています');
        print('auth.usersテーブルとの関連に問題があります');
        print('Supabaseダッシュボードで以下のSQLを実行してください：');
        print('---');
        print('ALTER TABLE guilds DROP CONSTRAINT IF EXISTS guilds_leader_id_fkey;');
        print('ALTER TABLE guild_members DROP CONSTRAINT IF EXISTS guild_members_user_id_fkey;');
        print('---');
      }
    }
    
  } catch (e) {
    print('予期しないエラー: $e');
  }
  
  print('\n=== テスト終了 ===');
}