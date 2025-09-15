import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== ガチャエラー診断 ===\n');
    
    // 1. 認証ユーザーの確認
    print('1. 認証状態の確認:');
    await supabase.auth.signInWithPassword(
      email: 'test@example.com',
      password: 'password123',
    );
    
    final user = supabase.auth.currentUser;
    if (user != null) {
      print('  ✓ ユーザーID: ${user.id}');
    } else {
      print('  ✗ ユーザーが認証されていません');
      return;
    }
    
    // 2. crystalsテーブルのユーザーデータ確認
    print('\n2. crystalsテーブルの確認:');
    final crystals = await supabase
        .from('crystals')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();
    
    if (crystals != null) {
      print('  ✓ 結晶データ存在');
      print('  - blue_crystals: ${crystals['blue_crystals']}');
      print('  - rainbow_crystals: ${crystals['rainbow_crystals']}');
    } else {
      print('  ✗ 結晶データが存在しません - 作成します');
      await supabase.from('crystals').insert({
        'user_id': user.id,
        'blue_crystals': 100,
        'rainbow_crystals': 10,
      });
      print('  ✓ 結晶データを作成しました');
    }
    
    // 3. ガチャプール確認
    print('\n3. ガチャプールの確認:');
    final pools = await supabase
        .from('gacha_pools')
        .select()
        .eq('is_active', true);
    
    if (pools.isNotEmpty) {
      print('  ✓ アクティブなガチャプール: ${pools.length}個');
      for (var pool in pools) {
        print('    - ${pool['name']} (ID: ${pool['id']})');
        print('      コスト: ${pool['single_cost']} ${pool['cost_type']}');
      }
    } else {
      print('  ✗ アクティブなガチャプールがありません');
    }
    
    // 4. perform_gacha関数の動作確認
    if (pools.isNotEmpty) {
      print('\n4. perform_gacha関数のテスト:');
      final poolId = pools[0]['id'];
      
      try {
        final result = await supabase.rpc(
          'perform_gacha',
          params: {
            'p_user_id': user.id,
            'p_pool_id': poolId,
            'p_count': 1,
          },
        );
        
        print('  ✓ ガチャ実行成功');
        print('  結果: $result');
      } catch (e) {
        print('  ✗ ガチャ実行エラー: $e');
        print('  詳細: ${e.toString()}');
      }
    }
    
    // 5. クライアント側実装の確認
    print('\n5. クライアント側実装のテスト:');
    if (pools.isNotEmpty) {
      final poolId = pools[0]['id'];
      
      // ガチャプールアイテムの確認
      final poolItems = await supabase
          .from('gacha_pool_items')
          .select('*, characters(*)')
          .eq('pool_id', poolId);
      
      if (poolItems.isNotEmpty) {
        print('  ✓ プールアイテム数: ${poolItems.length}');
        print('  キャラクター例:');
        for (var i = 0; i < 3 && i < poolItems.length; i++) {
          final char = poolItems[i]['characters'];
          if (char != null) {
            print('    - ${char['name']} (★${char['rarity']})');
          }
        }
      } else {
        print('  ✗ ガチャプールにアイテムがありません');
      }
    }
    
    print('\n=== 診断完了 ===');
    
  } catch (e) {
    print('エラー: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}