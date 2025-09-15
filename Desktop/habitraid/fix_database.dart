import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== Supabase データベース修正 ===\n');
    
    // 1. 全ユーザーを取得
    print('1. ユーザー情報の確認...');
    final users = await supabase
        .from('users')
        .select();
    
    print('  既存のユーザー数: ${users.length}');
    
    // auth.usersからユーザーIDを取得（認証ユーザー）
    // 注: auth.usersは直接アクセスできないため、crystalsテーブルから推測
    final knownUserIds = [
      'c0fd79a9-ab72-4808-a915-00f0fb8c2c86',  // kuromugi0715@gmail.com
    ];
    
    // 2. crystalsテーブルを初期化
    print('\n2. crystalsテーブルの修正...');
    
    for (final userId in knownUserIds) {
      // 既存のデータを確認
      final existing = await supabase
          .from('crystals')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existing == null) {
        // 新規作成
        print('  ユーザー $userId の結晶データを作成...');
        await supabase.from('crystals').insert({
          'user_id': userId,
          'blue_crystals': 100,
          'rainbow_crystals': 10,
          'green_crystals': 0,
          'gold_crystals': 0,
        });
        print('  ✓ 作成完了');
      } else {
        // 結晶が少ない場合は補充
        final blueCrystals = existing['blue_crystals'] ?? 0;
        final rainbowCrystals = existing['rainbow_crystals'] ?? 0;
        
        if (blueCrystals < 10) {
          print('  ユーザー $userId の青結晶を補充...');
          await supabase
              .from('crystals')
              .update({'blue_crystals': 100})
              .eq('user_id', userId);
          print('  ✓ 補充完了');
        }
        
        print('  現在の結晶: 青=$blueCrystals, 虹=$rainbowCrystals');
      }
    }
    
    // 3. ガチャプールの確認
    print('\n3. ガチャプールの確認...');
    final pools = await supabase
        .from('gacha_pools')
        .select()
        .eq('is_active', true);
    
    if (pools.isEmpty) {
      print('  ⚠ アクティブなガチャプールがありません');
      print('  デフォルトガチャプールを作成...');
      
      await supabase.from('gacha_pools').insert({
        'id': 'default-pool',
        'name': 'スタンダードガチャ',
        'description': '様々なキャラクターが登場する基本ガチャ',
        'cost_type': 'blue_crystal',
        'single_cost': 5,
        'multi_cost': 45,
        'is_active': true,
      });
      print('  ✓ ガチャプール作成完了');
    } else {
      print('  ✓ アクティブなガチャプール: ${pools.length}個');
      for (var pool in pools) {
        print('    - ${pool['name']} (${pool['cost_type']})');
      }
    }
    
    // 4. ガチャプールアイテムの確認
    print('\n4. ガチャプールアイテムの確認...');
    for (var pool in pools) {
      final items = await supabase
          .from('gacha_pool_items')
          .select('*, characters(*)')
          .eq('pool_id', pool['id']);
      
      print('  ${pool['name']}: ${items.length}個のキャラクター');
      
      if (items.isEmpty) {
        print('    ⚠ キャラクターがありません。追加が必要です。');
        
        // 全キャラクターを取得してプールに追加
        final allCharacters = await supabase
            .from('characters')
            .select();
        
        if (allCharacters.isNotEmpty) {
          print('    利用可能なキャラクター: ${allCharacters.length}個');
          print('    ガチャプールに追加中...');
          
          for (var char in allCharacters) {
            await supabase.from('gacha_pool_items').insert({
              'pool_id': pool['id'],
              'character_id': char['id'],
              'rate': char['rarity'] == 5 ? 0.03 : 
                      char['rarity'] == 4 ? 0.15 : 
                      char['rarity'] == 3 ? 0.30 : 0.52,
            });
          }
          print('    ✓ ${allCharacters.length}個のキャラクターを追加');
        }
      }
    }
    
    // 5. perform_gacha関数の存在確認
    print('\n5. perform_gacha関数のテスト...');
    try {
      // 最小限のテスト実行
      final testResult = await supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': knownUserIds[0],
          'p_pool_id': pools.isNotEmpty ? pools[0]['id'] : 'default-pool',
          'p_count': 0,  // 0回実行でテスト
        },
      );
      print('  ✓ perform_gacha関数は正常に応答');
    } catch (e) {
      print('  ⚠ perform_gacha関数にエラー: $e');
      print('  関数の再作成が必要かもしれません');
    }
    
    print('\n=== 修正完了 ===');
    print('\n推奨事項:');
    print('1. Xcodeでアプリを再ビルドして実行');
    print('2. ガチャ画面でガチャを実行してテスト');
    print('3. エラーが続く場合はコンソールログを確認');
    
  } catch (e) {
    print('エラー: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}