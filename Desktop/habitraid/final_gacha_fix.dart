import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== ガチャシステム完全修正 ===\n');
    
    // 1. 既存のガチャプールをすべて削除
    print('1. 既存のガチャプールをクリア...');
    await supabase.from('gacha_pool_items').delete().neq('id', '00000000-0000-0000-0000-000000000000');
    await supabase.from('gacha_pools').delete().neq('id', '00000000-0000-0000-0000-000000000000');
    print('  ✓ 完了');
    
    // 2. 新しいガチャプールを作成（固定IDで）
    print('\n2. 新しいガチャプールを作成...');
    
    // UUID v4形式のIDを使用
    final standardPoolId = '11111111-1111-1111-1111-111111111111';
    final premiumPoolId = '22222222-2222-2222-2222-222222222222';
    
    await supabase.from('gacha_pools').insert([
      {
        'id': standardPoolId,
        'name': 'スタンダードガチャ',
        'description': '基本のガチャプール',
        'cost_type': 'blue_crystal',
        'single_cost': 5,
        'multi_cost': 45,
        'is_active': true,
      },
      {
        'id': premiumPoolId,
        'name': 'プレミアムガチャ',
        'description': 'レアキャラが出やすい',
        'cost_type': 'rainbow_crystal',
        'single_cost': 10,
        'multi_cost': 90,
        'is_active': true,
      },
    ]);
    print('  ✓ プール作成完了');
    print('    - スタンダード: $standardPoolId');
    print('    - プレミアム: $premiumPoolId');
    
    // 3. キャラクターを取得
    print('\n3. キャラクターを取得...');
    final characters = await supabase.from('characters').select();
    print('  キャラクター数: ${characters.length}');
    
    // 4. プールにキャラクターを追加
    print('\n4. プールにキャラクターを追加...');
    
    for (var char in characters) {
      // 両方のプールに追加
      await supabase.from('gacha_pool_items').insert([
        {
          'pool_id': standardPoolId,
          'character_id': char['id'],
          'rate': 1.0,
        },
        {
          'pool_id': premiumPoolId,
          'character_id': char['id'],
          'rate': 1.0,
        },
      ]);
    }
    print('  ✓ ${characters.length}個のキャラクターを各プールに追加');
    
    // 5. テストユーザーの結晶を確認
    print('\n5. テストユーザーの結晶を確認...');
    
    // テストユーザーIDを取得
    final testUserId = 'c0fd79a9-ab72-4808-a915-00f0fb8c2c86';
    
    var crystals = await supabase
        .from('crystals')
        .select()
        .eq('user_id', testUserId)
        .maybeSingle();
    
    if (crystals == null) {
      print('  結晶データがないので作成...');
      await supabase.from('crystals').insert({
        'user_id': testUserId,
        'blue_crystals': 1000,  // テスト用に大量に
        'rainbow_crystals': 100,
        'green_crystals': 0,
        'gold_crystals': 0,
      });
      print('  ✓ 結晶データ作成完了');
    } else {
      // 結晶を大量に設定
      await supabase
          .from('crystals')
          .update({
            'blue_crystals': 1000,
            'rainbow_crystals': 100,
          })
          .eq('user_id', testUserId);
      print('  ✓ 結晶を補充');
    }
    
    print('\n=== 修正完了 ===');
    print('\n重要: Flutterコードで以下のIDを使用してください:');
    print('  スタンダードプール: standard-pool-001');
    print('  プレミアムプール: premium-pool-001');
    
  } catch (e) {
    print('エラー: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}