import 'package:supabase/supabase.dart';
import 'dart:io';
import 'package:uuid/uuid.dart';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  final uuid = Uuid();
  
  try {
    print('=== Supabaseガチャシステム完全セットアップ ===\n');
    
    // ステップ1: 既存のガチャ関連テーブルを確認
    print('ステップ1: テーブル状態を確認...');
    
    // gacha_poolsテーブルが存在するか確認
    bool gachaPoolsExists = false;
    try {
      await supabase.from('gacha_pools').select('id').limit(1);
      gachaPoolsExists = true;
      print('  ✓ gacha_poolsテーブルが存在します');
    } catch (e) {
      print('  ⚠️ gacha_poolsテーブルが存在しません');
    }
    
    // ステップ2: 既存データをクリア
    if (gachaPoolsExists) {
      print('\nステップ2: 既存データをクリア...');
      try {
        // 依存関係の順序でクリア
        await supabase.from('gacha_history').delete().neq('id', '00000000-0000-0000-0000-000000000000');
        print('  ✓ gacha_historyクリア');
      } catch (e) {
        print('  ⚠️ gacha_historyクリアをスキップ');
      }
      
      try {
        await supabase.from('user_characters').delete().neq('id', '00000000-0000-0000-0000-000000000000');
        print('  ✓ user_charactersクリア');
      } catch (e) {
        print('  ⚠️ user_charactersクリアをスキップ');
      }
      
      try {
        await supabase.from('gacha_pool_items').delete().neq('id', '00000000-0000-0000-0000-000000000000');
        print('  ✓ gacha_pool_itemsクリア');
      } catch (e) {
        print('  ⚠️ gacha_pool_itemsクリアをスキップ');
      }
      
      try {
        await supabase.from('gacha_pools').delete().neq('id', '00000000-0000-0000-0000-000000000000');
        print('  ✓ gacha_poolsクリア');
      } catch (e) {
        print('  ⚠️ gacha_poolsクリアをスキップ');
      }
    } else {
      print('\nステップ2: テーブルが存在しないためクリアをスキップ');
      print('\n==========================================');
      print('重要: ガチャテーブルが存在しません！');
      print('==========================================');
      print('\nSupabaseダッシュボードのSQL Editorで以下を実行してください:');
      print('1. create_gacha_tables.sqlの内容を実行');
      print('2. その後、このスクリプトを再実行');
      print('\n終了します。');
      exit(1);
    }
    
    // charactersテーブルの既存データもクリア
    try {
      await supabase.from('characters').delete().neq('id', '00000000-0000-0000-0000-000000000000');
      print('  ✓ charactersクリア');
    } catch (e) {
      print('  ⚠️ charactersクリアをスキップ');
    }
    
    // ステップ3: キャラクターデータを作成
    print('\nステップ3: キャラクターデータを作成...');
    
    // 固定UUIDを使用（テスト用）
    final charIds = [
      'a1111111-1111-1111-1111-111111111111', // SSR 龍神アオ
      'a2222222-2222-2222-2222-222222222222', // SSR 炎帝レッド
      'a3333333-3333-3333-3333-333333333333', // SSR 風神ミドリ
      'b1111111-1111-1111-1111-111111111111', // SR 剣士ユウキ
      'b2222222-2222-2222-2222-222222222222', // SR 魔法使いメイ
      'b3333333-3333-3333-3333-333333333333', // SR 騎士タケル
      'c1111111-1111-1111-1111-111111111111', // R 戦士ケン
      'c2222222-2222-2222-2222-222222222222', // R 弓手サラ
      'c3333333-3333-3333-3333-333333333333', // R 僧侶ヒカリ
      'd1111111-1111-1111-1111-111111111111', // N 見習いタロウ
      'd2222222-2222-2222-2222-222222222222', // N 村人ハナ
    ];
    
    final characters = [
      // SSRキャラクター
      {
        'id': charIds[0],
        'name': '龍神アオ',
        'rarity': 'SSR',
        'element': 'water',
        'base_hp': 500,
        'base_attack': 150,
        'base_defense': 100,
        'skills': [
          {'name': '蒼龍波', 'description': '強力な水属性攻撃', 'damage_multiplier': 3.0, 'cooldown': 5}
        ],
        'description': '伝説の龍神',
      },
      {
        'id': charIds[1],
        'name': '炎帝レッド',
        'rarity': 'SSR',
        'element': 'fire',
        'base_hp': 450,
        'base_attack': 180,
        'base_defense': 80,
        'skills': [
          {'name': '紅蓮爆炎', 'description': '全体火属性攻撃', 'damage_multiplier': 2.5, 'cooldown': 4}
        ],
        'description': '炎を司る帝王',
      },
      {
        'id': charIds[2],
        'name': '風神ミドリ',
        'rarity': 'SSR',
        'element': 'wind',
        'base_hp': 400,
        'base_attack': 160,
        'base_defense': 90,
        'skills': [
          {'name': '翠風斬', 'description': '素早い風属性攻撃', 'damage_multiplier': 2.8, 'cooldown': 3}
        ],
        'description': '風を操る神',
      },
      // SRキャラクター
      {
        'id': charIds[3],
        'name': '剣士ユウキ',
        'rarity': 'SR',
        'element': 'light',
        'base_hp': 350,
        'base_attack': 120,
        'base_defense': 80,
        'skills': [
          {'name': '光剣術', 'description': '光属性の剣技', 'damage_multiplier': 2.0, 'cooldown': 3}
        ],
        'description': '勇敢な剣士',
      },
      {
        'id': charIds[4],
        'name': '魔法使いメイ',
        'rarity': 'SR',
        'element': 'dark',
        'base_hp': 300,
        'base_attack': 140,
        'base_defense': 60,
        'skills': [
          {'name': '闇の魔法', 'description': '闇属性魔法攻撃', 'damage_multiplier': 2.2, 'cooldown': 4}
        ],
        'description': '謎多き魔法使い',
      },
      {
        'id': charIds[5],
        'name': '騎士タケル',
        'rarity': 'SR',
        'element': 'earth',
        'base_hp': 400,
        'base_attack': 100,
        'base_defense': 120,
        'skills': [
          {'name': '大地の守り', 'description': '防御力上昇', 'damage_multiplier': 1.5, 'cooldown': 5}
        ],
        'description': '頼れる騎士',
      },
      // Rキャラクター
      {
        'id': charIds[6],
        'name': '戦士ケン',
        'rarity': 'R',
        'element': 'fire',
        'base_hp': 250,
        'base_attack': 80,
        'base_defense': 60,
        'skills': [
          {'name': '火炎斬', 'description': '基本的な火属性攻撃', 'damage_multiplier': 1.5, 'cooldown': 2}
        ],
        'description': '熱血戦士',
      },
      {
        'id': charIds[7],
        'name': '弓手サラ',
        'rarity': 'R',
        'element': 'wind',
        'base_hp': 200,
        'base_attack': 90,
        'base_defense': 50,
        'skills': [
          {'name': '風の矢', 'description': '遠距離攻撃', 'damage_multiplier': 1.6, 'cooldown': 2}
        ],
        'description': '優秀な弓手',
      },
      {
        'id': charIds[8],
        'name': '僧侶ヒカリ',
        'rarity': 'R',
        'element': 'light',
        'base_hp': 280,
        'base_attack': 60,
        'base_defense': 70,
        'skills': [
          {'name': '聖なる光', 'description': '回復魔法', 'damage_multiplier': 1.0, 'cooldown': 3}
        ],
        'description': '心優しい僧侶',
      },
      // Nキャラクター
      {
        'id': charIds[9],
        'name': '見習いタロウ',
        'rarity': 'N',
        'element': null,
        'base_hp': 150,
        'base_attack': 50,
        'base_defense': 40,
        'skills': [
          {'name': '基本攻撃', 'description': '通常攻撃', 'damage_multiplier': 1.0, 'cooldown': 1}
        ],
        'description': '冒険を始めたばかりの見習い',
      },
      {
        'id': charIds[10],
        'name': '村人ハナ',
        'rarity': 'N',
        'element': null,
        'base_hp': 180,
        'base_attack': 40,
        'base_defense': 50,
        'skills': [
          {'name': '応援', 'description': '味方を応援', 'damage_multiplier': 0.8, 'cooldown': 2}
        ],
        'description': '元気な村人',
      },
    ];
    
    await supabase.from('characters').insert(characters);
    print('  ✓ ${characters.length}体のキャラクター作成完了');
    
    // ステップ4: ガチャプールを作成
    print('\nステップ4: ガチャプールを作成...');
    final pools = [
      {
        'id': '11111111-1111-1111-1111-111111111111',
        'name': 'スタンダードガチャ',
        'description': '基本のガチャプール',
        'cost_type': 'blue_crystal',
        'single_cost': 5,
        'multi_cost': 45,
        'is_active': true,
      },
      {
        'id': '22222222-2222-2222-2222-222222222222',
        'name': 'プレミアムガチャ',
        'description': 'SSR確率UP！',
        'cost_type': 'rainbow_crystal',
        'single_cost': 10,
        'multi_cost': 90,
        'is_active': true,
      },
    ];
    
    await supabase.from('gacha_pools').insert(pools);
    print('  ✓ ${pools.length}個のプール作成完了');
    
    // ステップ5: プールアイテムを設定
    print('\nステップ5: プールアイテムを設定...');
    final poolItems = [];
    
    // スタンダードプール
    final standardPoolId = '11111111-1111-1111-1111-111111111111';
    poolItems.addAll([
      // SSR (3%)
      {'pool_id': standardPoolId, 'character_id': charIds[0], 'rate': 1.0},
      {'pool_id': standardPoolId, 'character_id': charIds[1], 'rate': 1.0},
      {'pool_id': standardPoolId, 'character_id': charIds[2], 'rate': 1.0},
      // SR (15%)
      {'pool_id': standardPoolId, 'character_id': charIds[3], 'rate': 5.0},
      {'pool_id': standardPoolId, 'character_id': charIds[4], 'rate': 5.0},
      {'pool_id': standardPoolId, 'character_id': charIds[5], 'rate': 5.0},
      // R (40%)
      {'pool_id': standardPoolId, 'character_id': charIds[6], 'rate': 13.3},
      {'pool_id': standardPoolId, 'character_id': charIds[7], 'rate': 13.3},
      {'pool_id': standardPoolId, 'character_id': charIds[8], 'rate': 13.4},
      // N (42%)
      {'pool_id': standardPoolId, 'character_id': charIds[9], 'rate': 21.0},
      {'pool_id': standardPoolId, 'character_id': charIds[10], 'rate': 21.0},
    ]);
    
    // プレミアムプール
    final premiumPoolId = '22222222-2222-2222-2222-222222222222';
    poolItems.addAll([
      // SSR (10%)
      {'pool_id': premiumPoolId, 'character_id': charIds[0], 'rate': 3.3},
      {'pool_id': premiumPoolId, 'character_id': charIds[1], 'rate': 3.3},
      {'pool_id': premiumPoolId, 'character_id': charIds[2], 'rate': 3.4},
      // SR (30%)
      {'pool_id': premiumPoolId, 'character_id': charIds[3], 'rate': 10.0},
      {'pool_id': premiumPoolId, 'character_id': charIds[4], 'rate': 10.0},
      {'pool_id': premiumPoolId, 'character_id': charIds[5], 'rate': 10.0},
      // R (40%)
      {'pool_id': premiumPoolId, 'character_id': charIds[6], 'rate': 13.3},
      {'pool_id': premiumPoolId, 'character_id': charIds[7], 'rate': 13.3},
      {'pool_id': premiumPoolId, 'character_id': charIds[8], 'rate': 13.4},
      // N (20%)
      {'pool_id': premiumPoolId, 'character_id': charIds[9], 'rate': 10.0},
      {'pool_id': premiumPoolId, 'character_id': charIds[10], 'rate': 10.0},
    ]);
    
    await supabase.from('gacha_pool_items').insert(poolItems);
    print('  ✓ ${poolItems.length}個のアイテム設定完了');
    
    // ステップ6: テストユーザーの結晶を設定
    print('\nステップ6: テストユーザーの結晶を設定...');
    final testUserId = 'c0fd79a9-ab72-4808-a915-00f0fb8c2c86';
    
    // 既存の結晶データを確認
    final existingCrystals = await supabase
        .from('crystals')
        .select()
        .eq('user_id', testUserId)
        .maybeSingle();
    
    if (existingCrystals == null) {
      // 新規作成
      await supabase.from('crystals').insert({
        'user_id': testUserId,
        'blue_crystals': 1000,
        'rainbow_crystals': 100,
        'green_crystals': 0,
        'gold_crystals': 0,
      });
      print('  ✓ 結晶データを新規作成（Blue: 1000, Rainbow: 100）');
    } else {
      // 更新
      await supabase
          .from('crystals')
          .update({
            'blue_crystals': 1000,
            'rainbow_crystals': 100,
          })
          .eq('user_id', testUserId);
      print('  ✓ 結晶データを更新（Blue: 1000, Rainbow: 100）');
    }
    
    // ステップ7: データ確認
    print('\n=== データ確認 ===');
    
    final charCount = await supabase.from('characters').select('id');
    print('Characters: ${charCount.length}個');
    
    final poolCount = await supabase.from('gacha_pools').select('id').eq('is_active', true);
    print('Active Pools: ${poolCount.length}個');
    
    final itemCount = await supabase.from('gacha_pool_items').select('id');
    print('Pool Items: ${itemCount.length}個');
    
    final crystalData = await supabase
        .from('crystals')
        .select()
        .eq('user_id', testUserId)
        .maybeSingle();
    
    if (crystalData != null) {
      print('\nTest User Crystals:');
      print('  Blue: ${crystalData['blue_crystals']}');
      print('  Rainbow: ${crystalData['rainbow_crystals']}');
    }
    
    print('\n==========================================');
    print('✅ セットアップ完了！');
    print('==========================================');
    print('\n使用するプールID:');
    print('  スタンダード: 11111111-1111-1111-1111-111111111111');
    print('  プレミアム: 22222222-2222-2222-2222-222222222222');
    print('\nアプリでガチャを試してください！');
    
  } catch (e) {
    print('\n❌ エラーが発生しました:');
    print(e);
    print('\nスタックトレース:');
    print(StackTrace.current);
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}