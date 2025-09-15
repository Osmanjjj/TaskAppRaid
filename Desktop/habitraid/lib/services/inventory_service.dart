import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class InventoryService {
  static final _supabase = supabase;
  
  // インベントリ内のアイテムを取得
  static Future<List<InventoryItem>> getInventory() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final response = await _supabase
          .from('user_inventory')
          .select('''
            *,
            item:items(*)
          ''')
          .eq('user_id', userId)
          .order('obtained_at', ascending: false);
      
      if (response == null || response is! List) return [];
      
      return response.map((data) => InventoryItem.fromJson(data)).toList();
    } catch (e) {
      print('インベントリ取得エラー: $e');
      return [];
    }
  }
  
  // 装備中のアイテムを取得
  static Future<Map<String, InventoryItem?>> getEquippedItems() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final response = await _supabase
          .from('user_inventory')
          .select('''
            *,
            item:items(*)
          ''')
          .eq('user_id', userId)
          .eq('is_equipped', true);
      
      if (response == null || response is! List) {
        return {};
      }
      
      final equipped = <String, InventoryItem?>{};
      for (var data in response) {
        final item = InventoryItem.fromJson(data);
        if (item.equipmentSlot != null) {
          equipped[item.equipmentSlot!] = item;
        }
      }
      
      return equipped;
    } catch (e) {
      print('装備取得エラー: $e');
      return {};
    }
  }
  
  // アイテムを装備する
  static Future<bool> equipItem(String inventoryId, String slot) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final result = await _supabase.rpc(
        'equip_item',
        params: {
          'p_user_id': userId,
          'p_inventory_id': inventoryId,
          'p_slot': slot,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('装備エラー: $e');
      return false;
    }
  }
  
  // アイテムを外す
  static Future<bool> unequipItem(String inventoryId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      await _supabase
          .from('user_inventory')
          .update({
            'is_equipped': false,
            'equipment_slot': null,
          })
          .eq('id', inventoryId)
          .eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('装備解除エラー: $e');
      return false;
    }
  }
  
  // アイテムを売却
  static Future<bool> sellItem(String inventoryId, int quantity) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // インベントリからアイテム情報を取得
      final itemData = await _supabase
          .from('user_inventory')
          .select('*, item:items(*)')
          .eq('id', inventoryId)
          .eq('user_id', userId)
          .single();
      
      if (itemData == null) return false;
      
      final currentQuantity = itemData['quantity'] as int;
      final sellPrice = (itemData['item']['sell_price'] as int) * quantity;
      
      if (currentQuantity == quantity) {
        // 全て売却する場合は削除
        await _supabase
            .from('user_inventory')
            .delete()
            .eq('id', inventoryId)
            .eq('user_id', userId);
      } else {
        // 一部売却の場合は数量を減らす
        await _supabase
            .from('user_inventory')
            .update({'quantity': currentQuantity - quantity})
            .eq('id', inventoryId)
            .eq('user_id', userId);
      }
      
      // TODO: ゴールドを追加する処理
      print('売却価格: $sellPrice ゴールド');
      
      // 履歴に記録
      await _supabase.from('item_history').insert({
        'user_id': userId,
        'item_id': itemData['item_id'],
        'action_type': 'sold',
        'quantity': quantity,
        'metadata': {'sell_price': sellPrice},
      });
      
      return true;
    } catch (e) {
      print('売却エラー: $e');
      return false;
    }
  }
  
  // アイテムをロック/アンロック
  static Future<bool> toggleItemLock(String inventoryId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // 現在のロック状態を取得
      final response = await _supabase
          .from('user_inventory')
          .select('locked')
          .eq('id', inventoryId)
          .eq('user_id', userId)
          .single();
      
      if (response == null) return false;
      
      final currentLocked = response['locked'] as bool;
      
      // ロック状態を反転
      await _supabase
          .from('user_inventory')
          .update({'locked': !currentLocked})
          .eq('id', inventoryId)
          .eq('user_id', userId);
      
      return true;
    } catch (e) {
      print('ロック切り替えエラー: $e');
      return false;
    }
  }
  
  // インベントリにアイテムを追加（ガチャ等から）
  static Future<bool> addItemToInventory(String itemId, int quantity, String source) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final result = await _supabase.rpc(
        'add_item_to_inventory',
        params: {
          'p_user_id': userId,
          'p_item_id': itemId,
          'p_quantity': quantity,
          'p_source': source,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('アイテム追加エラー: $e');
      return false;
    }
  }
}

// インベントリアイテムモデル
class InventoryItem {
  final String id;
  final String userId;
  final String itemId;
  final int quantity;
  final DateTime obtainedAt;
  final bool isEquipped;
  final String? equipmentSlot;
  final int enhancementLevel;
  final bool locked;
  final Item item;
  
  InventoryItem({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.quantity,
    required this.obtainedAt,
    required this.isEquipped,
    this.equipmentSlot,
    required this.enhancementLevel,
    required this.locked,
    required this.item,
  });
  
  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      itemId: json['item_id'] ?? '',
      quantity: json['quantity'] ?? 1,
      obtainedAt: json['obtained_at'] != null 
          ? DateTime.parse(json['obtained_at'])
          : DateTime.now(),
      isEquipped: json['is_equipped'] ?? false,
      equipmentSlot: json['equipment_slot'],
      enhancementLevel: json['enhancement_level'] ?? 0,
      locked: json['locked'] ?? false,
      item: Item.fromJson(json['item'] ?? {}),
    );
  }
}

// アイテムモデル
class Item {
  final String id;
  final String name;
  final String? description;
  final String itemType;
  final String rarity;
  final Map<String, dynamic> baseStats;
  final List<dynamic> specialEffects;
  final String iconEmoji;
  final bool sellable;
  final int sellPrice;
  final int maxStack;
  
  Item({
    required this.id,
    required this.name,
    this.description,
    required this.itemType,
    required this.rarity,
    required this.baseStats,
    required this.specialEffects,
    required this.iconEmoji,
    required this.sellable,
    required this.sellPrice,
    required this.maxStack,
  });
  
  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown Item',
      description: json['description'],
      itemType: json['item_type'] ?? 'material',
      rarity: json['rarity'] ?? 'N',
      baseStats: json['base_stats'] ?? {},
      specialEffects: json['special_effects'] ?? [],
      iconEmoji: json['icon_emoji'] ?? '🎁',
      sellable: json['sellable'] ?? true,
      sellPrice: json['sell_price'] ?? 0,
      maxStack: json['max_stack'] ?? 999,
    );
  }
  
  int get rarityColor {
    switch (rarity) {
      case 'UR': return 0xFF9C27B0; // 紫
      case 'SSR': return 0xFFFF9800; // オレンジ
      case 'SR': return 0xFF2196F3; // 青
      case 'R': return 0xFF4CAF50; // 緑
      case 'N': return 0xFF9E9E9E; // グレー
      default: return 0xFF9E9E9E;
    }
  }
  
  String get typeLabel {
    switch (itemType) {
      case 'weapon': return '武器';
      case 'armor': return '防具';
      case 'accessory': return 'アクセサリー';
      case 'consumable': return '消耗品';
      case 'material': return '素材';
      default: return 'その他';
    }
  }
}