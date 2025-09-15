import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/character.dart';
import '../main.dart';

class CharacterService {
  static final _supabase = supabase;

  // 全キャラクターを取得
  static Future<List<Character>> getAllCharacters() async {
    try {
      final response = await _supabase
          .from('characters')
          .select('*, character_skills(*)')
          .order('rarity', ascending: false)
          .order('name');

      return (response as List)
          .map((data) => Character.fromJson(data))
          .toList();
    } catch (e) {
      print('キャラクター取得エラー: $e');
      return [];
    }
  }

  // スターターキャラクターを取得
  static Future<List<Character>> getStarterCharacters() async {
    try {
      final response = await _supabase
          .from('characters')
          .select('*, character_skills(*)')
          .eq('is_starter', true)
          .order('name');

      return (response as List)
          .map((data) => Character.fromJson(data))
          .toList();
    } catch (e) {
      print('スターターキャラクター取得エラー: $e');
      return [];
    }
  }

  // ユーザーのキャラクターを取得
  static Future<List<UserCharacter>> getUserCharacters() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _supabase
          .from('user_characters')
          .select('''
            *,
            characters:character_id(
              *,
              character_skills(*)
            )
          ''')
          .eq('user_id', userId)
          .order('obtained_at', ascending: false);

      return (response as List)
          .map((data) => UserCharacter.fromJson(data))
          .toList();
    } catch (e) {
      print('ユーザーキャラクター取得エラー: $e');
      return [];
    }
  }

  // アクティブキャラクターを取得
  static Future<UserCharacter?> getActiveCharacter() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('user_characters')
          .select('''
            *,
            characters:character_id(
              *,
              character_skills(*)
            )
          ''')
          .eq('user_id', userId)
          .eq('is_active', true)
          .maybeSingle();

      if (response == null) return null;

      return UserCharacter.fromJson(response);
    } catch (e) {
      print('アクティブキャラクター取得エラー: $e');
      return null;
    }
  }

  // アクティブキャラクターを設定
  static Future<bool> setActiveCharacter(String userCharacterId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      // 現在のアクティブキャラクターを解除
      await _supabase
          .from('user_characters')
          .update({'is_active': false})
          .eq('user_id', userId)
          .eq('is_active', true);

      // 新しいアクティブキャラクターを設定
      await _supabase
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

  // キャラクターのロック状態を切り替え
  static Future<bool> toggleCharacterLock(String userCharacterId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      // 現在のロック状態を取得
      final response = await _supabase
          .from('user_characters')
          .select('is_locked')
          .eq('id', userCharacterId)
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) return false;

      final currentLockState = response['is_locked'] ?? false;

      // ロック状態を切り替え
      await _supabase
          .from('user_characters')
          .update({'is_locked': !currentLockState})
          .eq('id', userCharacterId)
          .eq('user_id', userId);

      return true;
    } catch (e) {
      print('キャラクターロック切り替えエラー: $e');
      return false;
    }
  }

  // キャラクターレベルアップ（新しい方式）
  static Future<Map<String, dynamic>?> levelUpCharacter(
    String userCharacterId,
    int expGained,
  ) async {
    try {
      final response = await _supabase.rpc(
        'level_up_character',
        params: {
          'p_user_character_id': userCharacterId,
          'p_exp_gained': expGained,
        },
      );

      if (response == null || response.isEmpty) return null;

      return response[0] as Map<String, dynamic>;
    } catch (e) {
      print('キャラクターレベルアップエラー: $e');
      return null;
    }
  }

  // 経験値を追加（改良版）
  static Future<bool> addExperience(String userCharacterId, int exp) async {
    try {
      final result = await levelUpCharacter(userCharacterId, exp);
      return result != null;
    } catch (e) {
      print('経験値追加エラー: $e');
      return false;
    }
  }

  // ガチャプールを取得
  static Future<List<GachaPool>> getGachaPools() async {
    try {
      final response = await _supabase
          .from('gacha_pools')
          .select()
          .eq('is_active', true)
          .order('pool_type')
          .order('pool_name');

      return (response as List)
          .map((data) => GachaPool.fromJson(data))
          .toList();
    } catch (e) {
      print('ガチャプール取得エラー: $e');
      return [];
    }
  }

  // ガチャを実行
  static Future<List<GachaResult>> performGacha(
    String poolId,
    String pullType,
  ) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _supabase.rpc(
        'perform_gacha',
        params: {
          'p_user_id': userId,
          'p_pool_id': poolId,
          'p_pull_type': pullType,
        },
      );

      if (response == null) return [];

      return (response as List)
          .map((data) => GachaResult.fromJson(data))
          .toList();
    } catch (e) {
      print('ガチャ実行エラー: $e');
      throw e;
    }
  }

  // ガチャ履歴を取得
  static Future<List<Map<String, dynamic>>> getGachaHistory({
    int limit = 50,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _supabase
          .from('gacha_history')
          .select('''
            *,
            characters:character_id(
              name,
              rarity,
              element
            ),
            gacha_pools:pool_id(
              pool_name
            )
          ''')
          .eq('user_id', userId)
          .order('pulled_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('ガチャ履歴取得エラー: $e');
      return [];
    }
  }

  // スターターキャラクターを選択
  static Future<bool> selectStarterCharacter(String characterId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      // キャラクターが既に所持されているか確認
      final existing = await _supabase
          .from('user_characters')
          .select('id')
          .eq('user_id', userId)
          .eq('character_id', characterId)
          .maybeSingle();

      if (existing != null) {
        // 既に所持している場合はアクティブに設定
        return await setActiveCharacter(existing['id']);
      }

      // キャラクター情報を取得
      final characterResponse = await _supabase
          .from('characters')
          .select('base_hp')
          .eq('id', characterId)
          .eq('is_starter', true)
          .maybeSingle();

      if (characterResponse == null) return false;

      // 新しくキャラクターを付与
      final insertResponse = await _supabase
          .from('user_characters')
          .insert({
            'user_id': userId,
            'character_id': characterId,
            'current_hp': characterResponse['base_hp'],
            'current_mp': 100,
            'is_active': true,
          })
          .select()
          .single();

      return insertResponse != null;
    } catch (e) {
      print('スターターキャラクター選択エラー: $e');
      return false;
    }
  }

  // キャラクター所持確認
  static Future<bool> hasAnyCharacter() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;

      final response = await _supabase
          .from('user_characters')
          .select('id')
          .eq('user_id', userId)
          .limit(1);

      return (response as List).isNotEmpty;
    } catch (e) {
      print('キャラクター所持確認エラー: $e');
      return false;
    }
  }

  // キャラクターの詳細を取得
  static Future<UserCharacter?> getUserCharacterDetail(String userCharacterId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('user_characters')
          .select('''
            *,
            characters:character_id(
              *,
              character_skills(*)
            )
          ''')
          .eq('id', userCharacterId)
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) return null;

      return UserCharacter.fromJson(response);
    } catch (e) {
      print('キャラクター詳細取得エラー: $e');
      return null;
    }
  }

  // スターターキャラクターを作成（初回ログイン時用）
  static Future<UserCharacter?> createStarterCharacter() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      // Get a starter character
      final starterResponse = await _supabase
          .from('characters')
          .select()
          .eq('is_starter', true)
          .limit(1)
          .maybeSingle();

      if (starterResponse == null) return null;

      final starterId = starterResponse['id'];
      
      // Create user character
      final response = await _supabase
          .from('user_characters')
          .insert({
            'user_id': userId,
            'character_id': starterId,
            'level': 1,
            'experience': 0,
            'current_hp': starterResponse['base_hp'],
            'current_mp': 100,
            'is_active': true,
            'obtained_at': DateTime.now().toIso8601String(),
          })
          .select('''
            *,
            characters:character_id(
              *,
              character_skills(*)
            )
          ''')
          .single();

      return UserCharacter.fromJson(response);
    } catch (e) {
      print('Error creating starter character: $e');
      return null;
    }
  }
}