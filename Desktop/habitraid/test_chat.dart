import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  // .envファイルを読み込む
  await dotenv.load(fileName: ".env");
  
  // Supabaseを初期化
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  
  final supabase = Supabase.instance.client;
  
  print('チャットシステムテスト開始\n');
  
  try {
    // 1. チャンネルテーブルが存在するか確認
    print('1. チャンネルテーブルを確認中...');
    try {
      final channels = await supabase
          .from('channels')
          .select()
          .limit(1);
      print('   ✓ channelsテーブルが存在します');
    } catch (e) {
      print('   ✗ channelsテーブルが見つかりません: $e');
      print('   → データベースマイグレーションを実行してください');
      return;
    }
    
    // 2. メッセージテーブルが存在するか確認
    print('\n2. メッセージテーブルを確認中...');
    try {
      final messages = await supabase
          .from('messages')
          .select()
          .limit(1);
      print('   ✓ messagesテーブルが存在します');
    } catch (e) {
      print('   ✗ messagesテーブルが見つかりません: $e');
      print('   → データベースマイグレーションを実行してください');
      return;
    }
    
    // 3. グローバルチャンネルが存在するか確認
    print('\n3. グローバルチャンネルを確認中...');
    final globalChannels = await supabase
        .from('channels')
        .select()
        .eq('type', 'global');
    
    if (globalChannels.isEmpty) {
      print('   グローバルチャンネルが存在しません。作成します...');
      await supabase
          .from('channels')
          .insert({
            'name': 'Global Chat',
            'type': 'global',
            'description': 'Everyone can chat here!',
            'is_active': true,
          });
      print('   ✓ グローバルチャンネルを作成しました');
    } else {
      print('   ✓ グローバルチャンネルが存在します');
      print('   チャンネル名: ${globalChannels[0]['name']}');
    }
    
    // 4. ギルドチャットテーブルが存在するか確認
    print('\n4. ギルドチャットテーブルを確認中...');
    try {
      final guildChat = await supabase
          .from('guild_chat')
          .select()
          .limit(1);
      print('   ✓ guild_chatテーブルが存在します');
    } catch (e) {
      print('   ✗ guild_chatテーブルが見つかりません: $e');
    }
    
    // 5. その他のチャット関連テーブルを確認
    print('\n5. その他のチャット関連テーブルを確認中...');
    final tables = [
      'channel_members',
      'message_reactions',
      'message_read_receipts',
      'user_presence',
    ];
    
    for (final table in tables) {
      try {
        await supabase
            .from(table)
            .select()
            .limit(1);
        print('   ✓ $table テーブルが存在します');
      } catch (e) {
        print('   ✗ $table テーブルが見つかりません');
      }
    }
    
    print('\n✅ チャットシステムの確認完了！');
    print('\nチャットを使用する準備ができました。');
    print('Flutterアプリを起動して、右上のチャットアイコンをタップしてください。');
    
  } catch (e) {
    print('\n❌ エラーが発生しました: $e');
    print('\n以下の手順を実行してください:');
    print('1. Supabaseダッシュボードにログイン');
    print('2. SQL Editorで supabase/migrations/30_create_chat_system.sql を実行');
    print('3. このテストを再度実行');
  }
}