import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(
    supabaseUrl, 
    supabaseAnonKey,
    authOptions: AuthClientOptions(
      autoRefreshToken: false,
    ),
  );
  
  try {
    print('=== Supabase SQL自動実行開始 ===\n');
    
    // サービスロール用の認証（管理者権限が必要）
    final serviceRoleKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1NDQwNDE5MiwiZXhwIjoyMDY5OTgwMTkyfQ._SibtUR6K5e7Qmhsa3JyEv-nUHRBTNkQ2f7YDqMqJ-o';
    
    final adminClient = SupabaseClient(
      supabaseUrl,
      serviceRoleKey,
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
      ),
    );
    
    // コマンドライン引数からSQLファイル名を取得
    final args = Platform.environment['DART_VM_OPTIONS']?.split(' ') ?? [];
    final sqlFileName = args.isNotEmpty ? args[0] : 'create_missing_tables.sql';
    
    // SQLスクリプトを読み込み
    final sqlFile = File(sqlFileName);
    final sqlContent = await sqlFile.readAsString();
    
    // SQLを個別のステートメントに分割
    final statements = sqlContent
        .split(';')
        .where((s) => s.trim().isNotEmpty && !s.trim().startsWith('--'))
        .map((s) => s.trim() + ';')
        .toList();
    
    print('実行するSQL文: ${statements.length}個\n');
    
    for (int i = 0; i < statements.length; i++) {
      final stmt = statements[i];
      
      // コメントや空白のみの文はスキップ
      if (stmt.trim().isEmpty || stmt.trim().startsWith('--')) {
        continue;
      }
      
      print('実行中 ${i + 1}/${statements.length}: ${stmt.substring(0, stmt.length > 50 ? 50 : stmt.length)}...');
      
      try {
        // RPCを使用してSQLを実行
        await adminClient.rpc('exec_sql', params: {'sql': stmt}).timeout(
          Duration(seconds: 10),
          onTimeout: () {
            print('  ⚠️ タイムアウト（スキップ）');
            return null;
          },
        );
        print('  ✓ 成功');
      } catch (e) {
        // エラーを無視して続行
        print('  ⚠️ エラー（続行）: ${e.toString().substring(0, 100)}');
      }
    }
    
    print('\n=== 実行完了 ===');
    print('\nデータ確認中...\n');
    
    // データ確認
    try {
      final characters = await supabase.from('characters').select().limit(5);
      print('Characters: ${characters.length}個');
      
      final pools = await supabase.from('gacha_pools').select();
      print('Gacha Pools: ${pools.length}個');
      
      final poolItems = await supabase.from('gacha_pool_items').select().limit(5);
      print('Pool Items: ${poolItems.length}個以上');
      
      final crystals = await supabase
          .from('crystals')
          .select()
          .eq('user_id', 'c0fd79a9-ab72-4808-a915-00f0fb8c2c86')
          .maybeSingle();
      
      if (crystals != null) {
        print('Test User Crystals: Blue=${crystals['blue_crystals']}, Rainbow=${crystals['rainbow_crystals']}');
      }
    } catch (e) {
      print('データ確認エラー: $e');
    }
    
  } catch (e) {
    print('エラー: $e');
  } finally {
    await supabase.dispose();
    await adminClient.dispose();
  }
  
  exit(0);
}