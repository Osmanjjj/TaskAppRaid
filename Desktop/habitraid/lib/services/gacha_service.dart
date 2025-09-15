import 'dart:math';
import '../main.dart';
import '../models/character.dart';

class GachaService {
  // ガチャプール一覧を取得
  static Future<List<GachaPool>> getGachaPools() async {
    try {
      print('ガチャプール取得開始...');
      
      final response = await supabase
          .from('gacha_pools')
          .select()
          .eq('is_active', true)
          .order('created_at');
      
      print('ガチャプール取得結果: $response');
      
      if (response == null) {
        print('レスポンスがnullです');
        return [];
      }
      
      if (response is! List) {
        print('レスポンスがListではありません: ${response.runtimeType}');
        return [];
      }
      
      if (response.isEmpty) {
        print('ガチャプールが空です。ハードコードされたプールを返します');
        return [
          GachaPool(
            id: '11111111-1111-1111-1111-111111111111',
            name: 'スタンダードガチャ',
            description: '基本のガチャプール',
            costType: 'blue_crystal',
            singleCost: 5,
            multiCost: 45,
            isActive: true,
          ),
        ];
      }
      
      final pools = (response as List)
          .map((pool) => GachaPool.fromJson(pool))
          .toList();
      
      print('ガチャプール数: ${pools.length}');
      for (var pool in pools) {
        print('プール: ${pool.name} (ID: ${pool.id}, ${pool.costType})');
      }
      
      return pools;
    } catch (e) {
      print('ガチャプール取得エラー: $e');
      print('エラー詳細: ${e.runtimeType}');
      // エラー時もハードコードされたプールを返す
      return [
        GachaPool(
          id: '11111111-1111-1111-1111-111111111111',
          name: 'スタンダードガチャ',
          description: '基本のガチャプール',
          costType: 'blue_crystal',
          singleCost: 5,
          multiCost: 45,
          isActive: true,
        ),
      ];
    }
  }
  
  // 単発ガチャ実行
  static Future<GachaResult?> performSingleGacha(String poolId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ログインが必要です');
      }
      
      print('========== ガチャ実行開始 ==========');
      print('poolId: $poolId');
      print('userId: $userId');
      
      final result = await supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': userId,
          'p_pool_id': poolId,
          'p_count': 1,
        },
      );
      
      print('========== ガチャ実行結果 ==========');
      print('result type: ${result.runtimeType}');
      print('result: $result');
      
      if (result == null) {
        throw Exception('ガチャ実行エラー: 結果がnullです');
      }
      
      // エラーレスポンスをチェック
      if (result is Map && result['success'] == false) {
        print('エラー詳細: ${result['error'] ?? 'なし'}');
        print('SQLエラーコード: ${result['detail'] ?? 'なし'}');
        final errorMessage = result['message'] ?? 'ガチャ実行に失敗しました';
        final errorDetail = result['error'] ?? '';
        throw Exception('$errorMessage\n詳細: $errorDetail');
      }
      
      return GachaResult.fromJson(result);
    } catch (e) {
      print('========== ガチャ実行エラー ==========');
      print('エラー: $e');
      print('スタックトレース: ${StackTrace.current}');
      rethrow;
    }
  }
  
  // 10連ガチャ実行
  static Future<GachaResult?> performMultiGacha(String poolId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ログインが必要です');
      }
      
      print('10連ガチャ実行開始: poolId=$poolId, userId=$userId');
      
      final result = await supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': userId,
          'p_pool_id': poolId,
          'p_count': 10,
        },
      );
      
      print('10連ガチャ実行結果: $result');
      
      if (result == null) {
        throw Exception('ガチャ実行エラー: 結果がnullです');
      }
      
      // エラーレスポンスをチェック
      if (result is Map && result['success'] == false) {
        throw Exception(result['message'] ?? 'ガチャ実行に失敗しました');
      }
      
      return GachaResult.fromJson(result);
    } catch (e) {
      print('10連ガチャ実行エラー: $e');
      print('エラー詳細: ${e.toString()}');
      rethrow;
    }
  }
  
  // ユーザーの所持キャラクター一覧を取得
  static Future<List<UserCharacter>> getUserCharacters() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await supabase
          .from('user_characters')
          .select('''
            *,
            character:characters(*)
          ''')
          .eq('user_id', userId)
          .order('obtained_at', ascending: false);
      
      if (response == null) return [];
      
      return (response as List)
          .map((data) => UserCharacter.fromJson(data))
          .toList();
    } catch (e) {
      print('所持キャラクター取得エラー: $e');
      return [];
    }
  }
  
  // ガチャ履歴を取得
  static Future<List<GachaHistory>> getGachaHistory({int limit = 50}) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await supabase
          .from('gacha_history')
          .select('''
            *,
            character:characters(*),
            pool:gacha_pools(name)
          ''')
          .eq('user_id', userId)
          .order('pulled_at', ascending: false)
          .limit(limit);
      
      if (response == null) return [];
      
      return (response as List)
          .map((data) => GachaHistory.fromJson(data))
          .toList();
    } catch (e) {
      print('ガチャ履歴取得エラー: $e');
      return [];
    }
  }
  
  // キャラクターの詳細情報を取得
  static Future<Character?> getCharacterDetail(String characterId) async {
    try {
      final response = await supabase
          .from('characters')
          .select()
          .eq('id', characterId)
          .single();
      
      if (response == null) return null;
      
      return Character.fromJson(response);
    } catch (e) {
      print('キャラクター詳細取得エラー: $e');
      return null;
    }
  }
  
  // アクティブキャラクターを設定
  static Future<bool> setActiveCharacter(String userCharacterId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      // 現在のアクティブを解除
      await supabase
          .from('user_characters')
          .update({'is_active': false})
          .eq('user_id', userId);
      
      // 新しいアクティブを設定
      await supabase
          .from('user_characters')
          .update({'is_active': true})
          .eq('id', userCharacterId)
          .eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('アクティブキャラクター設定エラー: $e');
      return false;
    }
  }
}

// ガチャプールモデル
class GachaPool {
  final String id;
  final String name;
  final String? description;
  final String? bannerImageUrl;
  final String costType;
  final int singleCost;
  final int multiCost;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  
  GachaPool({
    required this.id,
    required this.name,
    this.description,
    this.bannerImageUrl,
    required this.costType,
    required this.singleCost,
    required this.multiCost,
    required this.isActive,
    this.startDate,
    this.endDate,
  });
  
  factory GachaPool.fromJson(Map<String, dynamic> json) {
    return GachaPool(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      bannerImageUrl: json['banner_image_url'],
      costType: json['cost_type'],
      singleCost: json['single_cost'] ?? 5,
      multiCost: json['multi_cost'] ?? 45,
      isActive: json['is_active'] ?? true,
      startDate: json['start_date'] != null 
          ? DateTime.parse(json['start_date']) 
          : null,
      endDate: json['end_date'] != null 
          ? DateTime.parse(json['end_date']) 
          : null,
    );
  }
  
  String get costEmoji {
    switch (costType) {
      case 'blue_crystal':
        return '💎';
      case 'rainbow_crystal':
        return '🌈';
      default:
        return '💎';
    }
  }
}

// ガチャ結果モデル
class GachaResult {
  final bool success;
  final String? message;
  final List<GachaResultItem> results;
  final int cost;
  final String costType;
  
  GachaResult({
    required this.success,
    this.message,
    required this.results,
    required this.cost,
    required this.costType,
  });
  
  factory GachaResult.fromJson(Map<String, dynamic> json) {
    List<GachaResultItem> results = [];
    
    if (json['results'] != null) {
      for (var item in json['results']) {
        results.add(GachaResultItem.fromJson(item));
      }
    }
    
    return GachaResult(
      success: json['success'] ?? false,
      message: json['message'],
      results: results,
      cost: json['cost'] ?? 0,
      costType: json['cost_type'] ?? 'blue_crystal',
    );
  }
}

// ガチャ結果アイテムモデル
class GachaResultItem {
  final String characterId;
  final Character character;
  final bool isNew;
  
  GachaResultItem({
    required this.characterId,
    required this.character,
    required this.isNew,
  });
  
  factory GachaResultItem.fromJson(Map<String, dynamic> json) {
    return GachaResultItem(
      characterId: json['character_id'],
      character: Character.fromJson(json['character']),
      isNew: json['is_new'] ?? false,
    );
  }
}

// ガチャ履歴モデル
class GachaHistory {
  final String id;
  final String userId;
  final String poolId;
  final String characterId;
  final Character? character;
  final String? poolName;
  final bool isNew;
  final DateTime pulledAt;
  
  GachaHistory({
    required this.id,
    required this.userId,
    required this.poolId,
    required this.characterId,
    this.character,
    this.poolName,
    required this.isNew,
    required this.pulledAt,
  });
  
  factory GachaHistory.fromJson(Map<String, dynamic> json) {
    return GachaHistory(
      id: json['id'],
      userId: json['user_id'],
      poolId: json['pool_id'],
      characterId: json['character_id'],
      character: json['character'] != null 
          ? Character.fromJson(json['character']) 
          : null,
      poolName: json['pool']?['name'],
      isNew: json['is_new'] ?? false,
      pulledAt: DateTime.parse(json['pulled_at']),
    );
  }
}