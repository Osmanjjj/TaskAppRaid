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
  
  try {
    print('Supabase接続テスト開始...');
    print('URL: ${dotenv.env['SUPABASE_URL']}');
    
    // テーブル一覧を取得
    final response = await supabase.rpc('get_table_list', params: {});
    print('テーブル一覧: $response');
  } catch (e) {
    // 代替方法: 各テーブルの存在確認
    print('RPCが使えないため、個別にテーブルを確認します...\n');
    
    final tables = [
      'users',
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
      'messages', // チャット用
      'channels', // チャット用
    ];
    
    for (final table in tables) {
      try {
        final result = await supabase
            .from(table)
            .select('*')
            .limit(1);
        print('✓ $table テーブルが存在します');
      } catch (e) {
        print('✗ $table テーブルが見つかりません: $e');
      }
    }
  }
  
  print('\n接続テスト完了');
}