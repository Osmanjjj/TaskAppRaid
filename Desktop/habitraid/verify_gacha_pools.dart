import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== ガチャプール検証 ===\n');
    
    // 1. すべてのガチャプールを取得
    print('1. すべてのガチャプール:');
    final allPools = await supabase
        .from('gacha_pools')
        .select();
    
    if (allPools.isEmpty) {
      print('  ⚠ ガチャプールが存在しません');
    } else {
      for (var pool in allPools) {
        print('  - ${pool['name']}');
        print('    ID: ${pool['id']}');
        print('    アクティブ: ${pool['is_active']}');
        print('    コストタイプ: ${pool['cost_type']}');
        print('    単発コスト: ${pool['single_cost']}');
      }
    }
    
    // 2. アクティブなプールのみ
    print('\n2. アクティブなガチャプール:');
    final activePools = await supabase
        .from('gacha_pools')
        .select()
        .eq('is_active', true);
    
    if (activePools.isEmpty) {
      print('  ⚠ アクティブなプールがありません。作成します...');
      
      // デフォルトプールを作成
      await supabase.from('gacha_pools').insert([
        {
          'name': 'スタンダードガチャ',
          'description': '基本のガチャプール',
          'cost_type': 'blue_crystal',
          'single_cost': 5,
          'multi_cost': 45,
          'is_active': true,
        },
        {
          'name': 'プレミアムガチャ',
          'description': 'レアキャラが出やすい',
          'cost_type': 'rainbow_crystal',
          'single_cost': 10,
          'multi_cost': 90,
          'is_active': true,
        },
      ]);
      
      print('  ✓ デフォルトプールを作成しました');
      
      // 再取得
      final newPools = await supabase
          .from('gacha_pools')
          .select()
          .eq('is_active', true);
      
      for (var pool in newPools) {
        print('  - ${pool['name']} (ID: ${pool['id']})');
      }
    } else {
      for (var pool in activePools) {
        print('  ✓ ${pool['name']} (ID: ${pool['id']})');
        
        // プールアイテム数を確認
        final items = await supabase
            .from('gacha_pool_items')
            .select('id')
            .eq('pool_id', pool['id']);
        
        print('    アイテム数: ${items.length}');
        
        if (items.isEmpty) {
          print('    ⚠ アイテムがありません。追加します...');
          
          // キャラクターを取得
          final characters = await supabase
              .from('characters')
              .select('id')
              .limit(11);
          
          if (characters.isNotEmpty) {
            for (var char in characters) {
              await supabase.from('gacha_pool_items').insert({
                'pool_id': pool['id'],
                'character_id': char['id'],
                'rate': 1.0,
              });
            }
            print('    ✓ ${characters.length}個のキャラクターを追加');
          }
        }
      }
    }
    
    // 3. 最初のアクティブプールIDを表示
    print('\n3. 使用すべきプールID:');
    final firstPool = activePools.isNotEmpty ? activePools[0] : null;
    if (firstPool != null) {
      print('  コピーして使用してください:');
      print('  ${firstPool['id']}');
      print('  名前: ${firstPool['name']}');
    }
    
    print('\n=== 完了 ===');
    
  } catch (e) {
    print('エラー: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}