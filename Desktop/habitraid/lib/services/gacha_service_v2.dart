import 'dart:math';
import '../main.dart';
import '../models/character.dart';
import '../models/crystal.dart';
import 'gacha_service.dart';

class GachaServiceV2 {
  // クライアント側でガチャを実行する新しい実装
  static Future<GachaResult?> performSingleGachaClient(String poolId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        print('エラー: ユーザーIDがnull');
        print('currentUser: ${supabase.auth.currentUser}');
        throw Exception('ログインが必要です。アプリを再起動してログインしてください');
      }
      
      print('========== クライアント側ガチャ実行開始 ==========');
      print('poolId: $poolId');
      print('userId: $userId');
      
      // 1. ガチャプールを取得
      print('ガチャプール取得: poolId=$poolId');
      final poolResponse = await supabase
          .from('gacha_pools')
          .select()
          .eq('id', poolId)
          .eq('is_active', true)
          .maybeSingle();
      
      if (poolResponse == null) {
        print('エラー: ガチャプールが見つかりません (poolId: $poolId)');
        throw Exception('ガチャプールが見つかりません。ID: $poolId');
      }
      
      print('プール取得成功: ${poolResponse['name']}');
      
      final singleCost = poolResponse['single_cost'] ?? 5;
      final costType = poolResponse['cost_type'] ?? 'blue_crystal';
      
      // 2. 結晶を確認（存在しない場合は作成）
      var crystalResponse = await supabase
          .from('crystals')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      // 結晶データが存在しない場合は初期化
      if (crystalResponse == null) {
        print('結晶データが存在しません。初期データを作成します。');
        print('userId: $userId');
        
        try {
          await supabase.from('crystals').insert({
            'user_id': userId,
            'blue_crystals': 100,  // 初期ボーナス
            'rainbow_crystals': 10,  // 初期ボーナス
            'green_crystals': 0,
            'gold_crystals': 0,
          });
          print('結晶データ作成成功');
        } catch (e) {
          print('結晶データ作成エラー: $e');
          // 既に存在する可能性があるので続行
        }
        
        // 再取得
        crystalResponse = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
            
        if (crystalResponse == null) {
          print('エラー: 結晶データの取得に失敗');
          throw Exception('結晶データの初期化に失敗しました');
        }
      }
      
      int currentCrystals = 0;
      if (crystalResponse != null) {
        if (costType == 'blue_crystal') {
          currentCrystals = crystalResponse['blue_crystals'] ?? 0;
        } else if (costType == 'rainbow_crystal') {
          currentCrystals = crystalResponse['rainbow_crystals'] ?? 0;
        }
        print('現在の結晶: $currentCrystals $costType');
      }
      
      if (currentCrystals < singleCost) {
        throw Exception('結晶が不足しています（必要: $singleCost、現在: $currentCrystals）');
      }
      
      // 3. ガチャプールアイテムを取得
      print('ガチャプールアイテム取得中: pool_id=$poolId');
      final poolItems = await supabase
          .from('gacha_pool_items')
          .select('*, characters(*)')
          .eq('pool_id', poolId);
      
      print('取得結果: ${poolItems?.runtimeType}');
      print('ガチャプールアイテム数: ${poolItems?.length ?? 0}');
      
      if (poolItems == null) {
        print('エラー: poolItemsがnull');
        throw Exception('ガチャプールアイテムの取得に失敗しました');
      }
      
      if (poolItems.isEmpty) {
        print('エラー: poolItemsが空');
        throw Exception('ガチャプールにキャラクターがありません（pool_id: $poolId）');
      }
      
      // null値を持つアイテムを除外
      final validItems = poolItems.where((item) {
        final hasCharacter = item['characters'] != null;
        if (!hasCharacter) {
          print('警告: キャラクターデータがnullのアイテム: ${item['id']}');
        }
        return hasCharacter;
      }).toList();
      
      if (validItems.isEmpty) {
        print('エラー: 有効なアイテムが0個');
        throw Exception('有効なキャラクターデータがありません');
      }
      
      print('有効なアイテム数: ${validItems.length}');
      
      // 4. ランダムにキャラクターを選択
      final random = Random();
      final selectedItem = validItems[random.nextInt(validItems.length)];
      print('選択されたアイテム: $selectedItem');
      
      final character = selectedItem['characters'];
      if (character == null) {
        print('エラー: 選択されたアイテムのキャラクターがnull');
        print('アイテムID: ${selectedItem['id']}');
        print('character_id: ${selectedItem['character_id']}');
        throw Exception('キャラクター情報の取得に失敗しました');
      }
      
      // キャラクターデータの検証
      if (character['id'] == null) {
        print('エラー: キャラクターIDがnull');
        throw Exception('キャラクターIDが無効です');
      }
      
      print('選択されたキャラクター: ${character['name']} (ID: ${character['id']})');
      
      final characterId = character['id'] as String;
      print('キャラクターID: $characterId');
      
      // 5. 既存の所持をチェック
      final existingUserChar = await supabase
          .from('user_characters')
          .select()
          .eq('user_id', userId)
          .eq('character_id', characterId)
          .maybeSingle();
      
      bool isNew = existingUserChar == null;
      
      // 6. user_charactersに挿入または更新
      if (isNew) {
        // 新規キャラクター - IDを明示的に生成して挿入
        final newId = _generateUuid();
        print('新規キャラクター挿入: id=$newId');
        
        await supabase.from('user_characters').insert({
          'id': newId,  // IDを明示的に指定
          'user_id': userId,
          'character_id': characterId,
          'level': 1,
          'experience': 0,
          'is_active': false,
          'obtained_at': DateTime.now().toIso8601String(),
        });
      } else {
        // 既存キャラクター - 経験値を追加
        await supabase
            .from('user_characters')
            .update({'experience': (existingUserChar['experience'] ?? 0) + 100})
            .eq('id', existingUserChar['id']);
      }
      
      // 7. 結晶を消費
      if (crystalResponse != null) {
        if (costType == 'blue_crystal') {
          await supabase
              .from('crystals')
              .update({'blue_crystals': currentCrystals - singleCost})
              .eq('user_id', userId);
        } else if (costType == 'rainbow_crystal') {
          await supabase
              .from('crystals')
              .update({'rainbow_crystals': currentCrystals - singleCost})
              .eq('user_id', userId);
        }
      }
      
      // 8. 履歴に記録
      await supabase.from('gacha_history').insert({
        'id': _generateUuid(),  // IDを明示的に指定
        'user_id': userId,
        'pool_id': poolId,
        'character_id': characterId,
        'is_new': isNew,
        'pulled_at': DateTime.now().toIso8601String(),
      });
      
      // 9. 結果を返す
      print('ガチャ結果作成中...');
      Character? characterObj;
      try {
        characterObj = Character.fromJson(character);
        print('キャラクターオブジェクト作成成功: ${characterObj.name}');
      } catch (e) {
        print('キャラクターオブジェクト作成エラー: $e');
        print('character データ: $character');
        throw Exception('キャラクターデータの解析に失敗しました: $e');
      }
      
      final result = GachaResult(
        success: true,
        results: [
          GachaResultItem(
            characterId: characterId,
            character: characterObj,
            isNew: isNew,
          ),
        ],
        cost: singleCost,
        costType: costType,
      );
      
      print('========== ガチャ成功 ==========');
      return result;
      
    } catch (e, stackTrace) {
      print('========== クライアント側ガチャエラー ==========');
      print('エラータイプ: ${e.runtimeType}');
      print('エラーメッセージ: $e');
      print('スタックトレース: $stackTrace');
      
      // より詳細なエラーメッセージを提供
      if (e.toString().contains('JWT')) {
        throw Exception('認証エラー: ログインし直してください');
      } else if (e.toString().contains('violates foreign key')) {
        throw Exception('データベースエラー: 参照整合性エラー');
      } else if (e.toString().contains('duplicate key')) {
        throw Exception('データベースエラー: 重複エラー');
      }
      
      rethrow;
    }
  }
  
  // UUIDを生成する関数
  static String _generateUuid() {
    final random = Random();
    final bytes = List<int>.generate(16, (i) => random.nextInt(256));
    
    // UUID v4のフォーマットに変換
    bytes[6] = (bytes[6] & 0x0f) | 0x40;  // Version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80;  // Variant bits
    
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }
}