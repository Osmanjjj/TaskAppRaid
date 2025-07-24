import 'item.dart';

class CollectibleCharacter {
  final String id;
  final String ownerCharacterId;
  final String collectedCharacterItemId;
  final DateTime obtainedAt;
  final bool isActive;
  final int experience;
  final int level;
  final Item? characterItem;
  final CharacterStats? stats;

  CollectibleCharacter({
    required this.id,
    required this.ownerCharacterId,
    required this.collectedCharacterItemId,
    required this.obtainedAt,
    required this.isActive,
    required this.experience,
    required this.level,
    this.characterItem,
    this.stats,
  });

  factory CollectibleCharacter.fromJson(Map<String, dynamic> json) {
    Item? item;
    CharacterStats? stats;
    
    if (json['item'] != null) {
      item = Item.fromJson(json['item']);
      if (item.characterStats != null) {
        stats = CharacterStats.fromJson(item.characterStats!);
      }
    }
    
    return CollectibleCharacter(
      id: json['id'],
      ownerCharacterId: json['owner_character_id'],
      collectedCharacterItemId: json['collected_character_item_id'],
      obtainedAt: DateTime.parse(json['obtained_at']),
      isActive: json['is_active'] ?? false,
      experience: json['experience'] ?? 0,
      level: json['level'] ?? 1,
      characterItem: item,
      stats: stats,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_character_id': ownerCharacterId,
      'collected_character_item_id': collectedCharacterItemId,
      'obtained_at': obtainedAt.toIso8601String(),
      'is_active': isActive,
      'experience': experience,
      'level': level,
      if (characterItem != null) 'item': characterItem!.toJson(),
    };
  }
}

class CharacterStats {
  final int hp;
  final int atk;
  final int def;
  final int speed;
  final String skill;

  CharacterStats({
    required this.hp,
    required this.atk,
    required this.def,
    required this.speed,
    required this.skill,
  });

  factory CharacterStats.fromJson(Map<String, dynamic> json) {
    return CharacterStats(
      hp: json['hp'] ?? 100,
      atk: json['atk'] ?? 10,
      def: json['def'] ?? 10,
      speed: json['speed'] ?? 10,
      skill: json['skill'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hp': hp,
      'atk': atk,
      'def': def,
      'speed': speed,
      'skill': skill,
    };
  }

  int get totalPower => hp + atk + def + speed;
}