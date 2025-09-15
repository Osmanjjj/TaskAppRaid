import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== ガチャデバッグテスト ===\n');
    
    // 1. テストユーザーでログイン
    print('1. ユーザーログイン中...');
    try {
      await supabase.auth.signInWithPassword(
        email: 'kuromugi0715@gmail.com',
        password: 'test1234',  // 実際のパスワードに変更してください
      );
      print('  ✓ ログイン成功');
    } catch (e) {
      print('  ⚠ ログインをスキップ: $e');
    }
    
    final userId = supabase.auth.currentUser?.id ?? 'c0fd79a9-ab72-4808-a915-00f0fb8c2c86';
    print('  ユーザーID: $userId\n');
    
    // 2. ガチャプールの確認
    print('2. アクティブなガチャプールを取得...');
    final pools = await supabase
        .from('gacha_pools')
        .select()
        .eq('is_active', true);
    
    if (pools.isEmpty) {
      print('  ✗ アクティブなガチャプールがありません');
      return;
    }
    
    print('  ✓ ${pools.length}個のプールが見つかりました:');
    for (var pool in pools) {
      print('    - ${pool['name']} (ID: ${pool['id']})');
    }
    
    // テスト用のプールを選択
    final testPool = pools[0];
    final poolId = testPool['id'];
    print('\n  テストプール: ${testPool['name']} (ID: $poolId)\n');
    
    // 3. プールアイテムの確認
    print('3. プールアイテムの確認...');
    final poolItems = await supabase
        .from('gacha_pool_items')
        .select('*, characters(*)')
        .eq('pool_id', poolId);
    
    print('  プールアイテム数: ${poolItems.length}');
    
    if (poolItems.isEmpty) {
      print('  ✗ プールにアイテムがありません');
      return;
    }
    
    // null値のチェック
    int nullCount = 0;
    int validCount = 0;
    for (var item in poolItems) {
      if (item['characters'] == null) {
        nullCount++;
        print('  ⚠ null character: item_id=${item['id']}, character_id=${item['character_id']}');
      } else {
        validCount++;
        if (validCount <= 3) {
          final char = item['characters'];
          print('  ✓ ${char['name']} (★${char['rarity']})');
        }
      }
    }
    
    if (validCount > 3) {
      print('  ... 他${validCount - 3}個のキャラクター');
    }
    
    print('\n  統計: 有効=${validCount}個, null=${nullCount}個\n');
    
    if (validCount == 0) {
      print('  ✗ 有効なキャラクターデータがありません');
      
      // characters テーブルの直接確認
      print('\n4. charactersテーブルの確認...');
      final characters = await supabase
          .from('characters')
          .select()
          .limit(5);
      
      print('  charactersテーブル: ${characters.length}個');
      for (var char in characters) {
        print('    - ${char['name']} (ID: ${char['id']})');
      }
      
      // pool_itemsのcharacter_idが正しいか確認
      print('\n5. character_idの整合性チェック...');
      for (var item in poolItems.take(3)) {
        final charId = item['character_id'];
        print('  Checking character_id: $charId');
        
        final directChar = await supabase
            .from('characters')
            .select()
            .eq('id', charId)
            .maybeSingle();
        
        if (directChar != null) {
          print('    ✓ 直接取得成功: ${directChar['name']}');
        } else {
          print('    ✗ 直接取得失敗: キャラクターが見つかりません');
        }
      }
      
      return;
    }
    
    // 4. ガチャシミュレーション
    print('4. ガチャシミュレーション...');
    final validItems = poolItems.where((item) => item['characters'] != null).toList();
    
    if (validItems.isEmpty) {
      print('  ✗ 有効なアイテムがありません');
      return;
    }
    
    // ランダム選択のテスト
    final testItem = validItems[0];
    final testChar = testItem['characters'];
    
    print('  テストキャラクター: ${testChar['name']}');
    print('  ID: ${testChar['id']}');
    print('  レアリティ: ${testChar['rarity']}');
    print('  属性: ${testChar['element']}');
    
    // Character.fromJsonのテスト
    print('\n5. Characterオブジェクト作成テスト...');
    try {
      // ここではテストのみ
      print('  キャラクターデータ構造:');
      testChar.forEach((key, value) {
        if (value != null) {
          print('    $key: ${value.runtimeType} = ${value.toString().substring(0, value.toString().length > 50 ? 50 : value.toString().length)}');
        }
      });
      print('  ✓ データ構造確認完了');
    } catch (e) {
      print('  ✗ エラー: $e');
    }
    
    print('\n=== デバッグ完了 ===');
    print('\n推奨事項:');
    if (nullCount > 0) {
      print('- ${nullCount}個のnullアイテムがあります。データベースのリレーションを確認してください');
    }
    if (validCount < 5) {
      print('- キャラクター数が少ないです。もっと追加することを検討してください');
    }
    print('- Xcodeでアプリを実行し、コンソールログを確認してください');
    
  } catch (e) {
    print('\nエラー: $e');
    print('スタックトレース: ${StackTrace.current}');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}