import 'dart:math';
import '../main.dart';
import '../models/character.dart';

class GachaService {
  // ガチャプール一覧を取得（完全修正版）
  static Future<List<GachaPool>> getGachaPools() async {
    try {
      print('========== ガチャプール取得開始 ==========');
      
      // 認証チェック
      final user = supabase.auth.currentUser;
      if (user == null) {
        print('警告: ユーザーがログインしていません');
        throw Exception('ログインが必要です');
      }
      print('ユーザーID: ${user.id}');
      
      final response = await supabase
          .from('gacha_pools')
          .select()
          .eq('is_active', true)
          .order('created_at');
      
      print('DBレスポンス: $response');
      
      if (response == null || response is! List || response.isEmpty) {
        print('プールが見つからないため、デフォルトプールを返します');
        return _getDefaultPools();
      }
      
      final pools = <GachaPool>[];
      for (var poolData in response) {
        try {
          pools.add(GachaPool.fromJson(poolData));
        } catch (e) {
          print('プール解析エラー: $e');
        }
      }
      
      if (pools.isEmpty) {
        print('解析可能なプールがないため、デフォルトプールを返します');
        return _getDefaultPools();
      }
      
      print('取得成功: ${pools.length}個のプール');
      return pools;
    } catch (e) {
      print('エラー発生: $e');
      return _getDefaultPools();
    }
  }
  
  // デフォルトプール
  static List<GachaPool> _getDefaultPools() {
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
      GachaPool(
        id: '22222222-2222-2222-2222-222222222222',
        name: 'プレミアムガチャ',
        description: 'レアキャラが出やすい',
        costType: 'rainbow_crystal',
        singleCost: 10,
        multiCost: 90,
        isActive: true,
      ),
    ];
  }
  
  // 単発ガチャ実行（完全修正版）
  static Future<GachaResult?> performSingleGacha(String poolId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ログインが必要です');
      }
      
      print('========== ガチャ実行開始 ==========');
      print('poolId: $poolId');
      print('userId: $userId');
      
      // 結晶の確認と初期化
      await _ensureUserCrystals(userId);
      
      // ガチャ実行
      final result = await supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': userId,
          'p_pool_id': poolId,
          'p_count': 1,
        },
      );
      
      print('RPCレスポンス: $result');
      
      if (result == null) {
        throw Exception('ガチャ結果が空です');
      }
      
      // エラーチェック
      if (result is Map && result['success'] == false) {
        final errorMessage = result['message'] ?? 'ガチャ実行に失敗しました';
        throw Exception(errorMessage);
      }
      
      return _parseGachaResult(result);
    } catch (e) {
      print('ガチャ実行エラー: $e');
      rethrow;
    }
  }
  
  // 10連ガチャ実行（完全修正版）
  static Future<GachaResult?> performMultiGacha(String poolId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ログインが必要です');
      }
      
      print('========== 10連ガチャ実行開始 ==========');
      print('poolId: $poolId');
      print('userId: $userId');
      
      // 結晶の確認と初期化
      await _ensureUserCrystals(userId);
      
      // ガチャ実行
      final result = await supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': userId,
          'p_pool_id': poolId,
          'p_count': 10,
        },
      );
      
      print('RPCレスポンス: $result');
      
      if (result == null) {
        throw Exception('ガチャ結果が空です');
      }
      
      // エラーチェック
      if (result is Map && result['success'] == false) {
        final errorMessage = result['message'] ?? 'ガチャ実行に失敗しました';
        throw Exception(errorMessage);
      }
      
      return _parseGachaResult(result);
    } catch (e) {
      print('10連ガチャ実行エラー: $e');
      rethrow;
    }
  }
  
  // ユーザーの結晶を確認・初期化
  static Future<void> _ensureUserCrystals(String userId) async {
    try {
      final response = await supabase
          .from('crystals')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      if (response == null) {
        print('結晶データがないので初期化します');
        await supabase.from('crystals').insert({
          'user_id': userId,
          'blue_crystals': 100,
          'rainbow_crystals': 10,
          'green_crystals': 0,
          'gold_crystals': 0,
        });
        print('結晶データを初期化しました');
      } else {
        print('結晶データ: $response');
      }
    } catch (e) {
      print('結晶確認エラー: $e');
    }
  }
  
  // ガチャ結果のパース（安全版）
  static GachaResult _parseGachaResult(dynamic result) {
    try {
      if (result is Map<String, dynamic>) {
        return GachaResult.fromJson(result);
      }
      
      // 基本的な結果を返す
      return GachaResult(
        success: true,
        message: 'ガチャを実行しました',
        results: [],
        cost: 0,
        costType: 'blue_crystal',
      );
    } catch (e) {
      print('結果パースエラー: $e');
      return GachaResult(
        success: false,
        message: 'ガチャ結果の処理中にエラーが発生しました',
        results: [],
        cost: 0,
        costType: 'blue_crystal',
      );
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
      
      if (response == null || response is! List) return [];
      
      final characters = <UserCharacter>[];
      for (var data in response) {
        try {
          characters.add(UserCharacter.fromJson(data));
        } catch (e) {
          print('キャラクター解析エラー: $e');
        }
      }
      
      return characters;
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
      
      if (response == null || response is! List) return [];
      
      final history = <GachaHistory>[];
      for (var data in response) {
        try {
          history.add(GachaHistory.fromJson(data));
        } catch (e) {
          print('履歴解析エラー: $e');
        }
      }
      
      return history;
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

// ガチャプールモデル（堅牢版）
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
      id: json['id'] ?? 'unknown-pool',
      name: json['name'] ?? 'Unknown Pool',
      description: json['description'],
      bannerImageUrl: json['banner_image_url'],
      costType: json['cost_type'] ?? 'blue_crystal',
      singleCost: json['single_cost'] ?? 5,
      multiCost: json['multi_cost'] ?? 45,
      isActive: json['is_active'] ?? true,
      startDate: json['start_date'] != null 
          ? DateTime.tryParse(json['start_date']) 
          : null,
      endDate: json['end_date'] != null 
          ? DateTime.tryParse(json['end_date']) 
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

// ガチャ結果モデル（堅牢版）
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
    
    if (json['results'] != null && json['results'] is List) {
      for (var item in json['results']) {
        try {
          if (item != null && item is Map<String, dynamic>) {
            results.add(GachaResultItem.fromJson(item));
          }
        } catch (e) {
          print('結果アイテム解析エラー: $e');
        }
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

// ガチャ結果アイテムモデル（堅牢版）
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
    // キャラクターデータの安全な取得
    Character character;
    if (json['character'] != null && json['character'] is Map<String, dynamic>) {
      character = Character.fromJson(json['character']);
    } else {
      // デフォルトキャラクター
      character = Character(
        id: json['character_id'] ?? 'unknown',
        name: 'Unknown Character',
        rarity: 'N',
        baseHp: 100,
        baseAttack: 50,
        baseDefense: 30,
        hpGrowthRate: 1.2,
        attackGrowthRate: 1.15,
        defenseGrowthRate: 1.1,
        skills: [],
        isStarter: false,
        createdAt: DateTime.now(),
      );
    }
    
    return GachaResultItem(
      characterId: json['character_id'] ?? 'unknown',
      character: character,
      isNew: json['is_new'] ?? false,
    );
  }
}

// ガチャ履歴モデル（堅牢版）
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
    Character? character;
    if (json['character'] != null && json['character'] is Map<String, dynamic>) {
      try {
        character = Character.fromJson(json['character']);
      } catch (e) {
        print('キャラクター解析エラー: $e');
      }
    }
    
    return GachaHistory(
      id: json['id'] ?? 'unknown',
      userId: json['user_id'] ?? 'unknown',
      poolId: json['pool_id'] ?? 'unknown',
      characterId: json['character_id'] ?? 'unknown',
      character: character,
      poolName: json['pool']?['name'],
      isNew: json['is_new'] ?? false,
      pulledAt: json['pulled_at'] != null 
          ? DateTime.tryParse(json['pulled_at']) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}