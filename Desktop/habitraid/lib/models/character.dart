
import 'dart:math';

class CharacterSkill {
  final String? id;
  final String? characterId;
  final String name;
  final String skillType;
  final String description;
  final int basePower;
  final int cooldown;
  final int mpCost;
  final int unlockLevel;
  final DateTime? createdAt;

  CharacterSkill({
    this.id,
    this.characterId,
    required this.name,
    required this.skillType,
    required this.description,
    required this.basePower,
    required this.cooldown,
    required this.mpCost,
    required this.unlockLevel,
    this.createdAt,
  });

  factory CharacterSkill.fromJson(Map<String, dynamic> json) {
    try {
      return CharacterSkill(
        id: json['id'],
        characterId: json['character_id'],
        name: json['skill_name'] ?? json['name'] ?? 'Unknown Skill',
        skillType: json['skill_type'] ?? 'attack',
        description: json['description'] ?? 'No description',
        basePower: json['base_power'] ?? 100,
        cooldown: json['cooldown'] ?? 0,
        mpCost: json['mp_cost'] ?? 10,
        unlockLevel: json['unlock_level'] ?? 1,
        createdAt: json['created_at'] != null 
            ? DateTime.parse(json['created_at'])
            : null,
      );
    } catch (e) {
      // エラー時はデフォルトスキルを返す
      return CharacterSkill(
        name: 'Default Skill',
        skillType: 'attack',
        description: 'A basic skill',
        basePower: 100,
        cooldown: 0,
        mpCost: 10,
        unlockLevel: 1,
      );
    }
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (characterId != null) 'character_id': characterId,
        'skill_name': name,
        'skill_type': skillType,
        'description': description,
        'base_power': basePower,
        'cooldown': cooldown,
        'mp_cost': mpCost,
        'unlock_level': unlockLevel,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };
}

class Character {
  final String id;
  final String name;
  final String rarity; // 'N', 'R', 'SR', 'SSR', 'UR'
  final String? element; // 'fire', 'water', 'earth', 'wind', 'light', 'dark'
  final int baseHp;
  final int baseAttack;
  final int baseDefense;
  final double hpGrowthRate;
  final double attackGrowthRate;
  final double defenseGrowthRate;
  final List<CharacterSkill> skills;
  final String? imageUrl;
  final String? description;
  final bool isStarter;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int level; // Added for premium widget
  final String characterClass; // Added for premium widget ('Warrior', 'Mage', 'Rogue')

  Character({
    required this.id,
    required this.name,
    required this.rarity,
    this.element,
    required this.baseHp,
    required this.baseAttack,
    required this.baseDefense,
    required this.hpGrowthRate,
    required this.attackGrowthRate,
    required this.defenseGrowthRate,
    required this.skills,
    this.imageUrl,
    this.description,
    required this.isStarter,
    required this.createdAt,
    this.updatedAt,
    this.level = 1,
    this.characterClass = 'Warrior',
  });

  // ヘルパープロパティ
  int get rarityStars {
    switch (rarity) {
      case 'N': return 1;
      case 'R': return 2;
      case 'SR': return 3;
      case 'SSR': return 4;
      case 'UR': return 5;
      default: return 1;
    }
  }
  
  int get rarityColor {
    switch (rarity) {
      case 'N': return 0xFF9E9E9E; // グレー
      case 'R': return 0xFF4CAF50; // 緑
      case 'SR': return 0xFF2196F3; // 青
      case 'SSR': return 0xFFFF9800; // オレンジ
      case 'UR': return 0xFF9C27B0; // 紫
      default: return 0xFF9E9E9E;
    }
  }
  
  String get elementEmoji {
    switch (element) {
      case 'fire': return '🔥';
      case 'water': return '💧';
      case 'earth': return '🌍';
      case 'wind': return '🌪️';
      case 'light': return '✨';
      case 'dark': return '🌙';
      default: return '⚔️';
    }
  }

  factory Character.fromJson(Map<String, dynamic> json) {
    List<CharacterSkill> skillsList = [];
    
    // skillsフィールドの処理を改善
    try {
      if (json['skills'] != null) {
        if (json['skills'] is List) {
          final skillList = json['skills'] as List;
          if (skillList.isNotEmpty) {
            skillsList = skillList
                .where((skill) => skill != null && skill is Map)
                .map((skill) => CharacterSkill.fromJson(skill as Map<String, dynamic>))
                .toList();
          }
        } else if (json['skills'] is Map) {
          final skillsMap = json['skills'] as Map<String, dynamic>;
          if (skillsMap.isNotEmpty) {
            // Mapの各エントリーを処理
            skillsMap.forEach((key, value) {
              if (value != null && value is Map) {
                try {
                  skillsList.add(CharacterSkill.fromJson(value as Map<String, dynamic>));
                } catch (e) {
                  print('スキルパースエラー ($key): $e');
                }
              }
            });
          }
        } else if (json['skills'] is String) {
          // JSON文字列の場合（稀にある）
          print('スキルが文字列形式: ${json['skills']}');
        }
      }
    } catch (e) {
      print('警告: skillsの処理でエラー: $e');
    }
    
    // スキルが空の場合はデフォルトスキルを追加
    if (skillsList.isEmpty) {
      skillsList.add(CharacterSkill(
        name: '基本攻撃',
        skillType: 'attack',
        description: '通常の攻撃',
        basePower: 100,
        cooldown: 0,
        mpCost: 0,
        unlockLevel: 1,
      ));
    }

    return Character(
      id: json['id'] ?? 'unknown-${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] ?? 'Unknown Character',
      rarity: json['rarity'] ?? 'N',
      element: json['element'],
      baseHp: json['base_hp'] ?? 100,
      baseAttack: json['base_attack'] ?? 50,
      baseDefense: json['base_defense'] ?? 30,
      hpGrowthRate: (json['hp_growth_rate'] ?? 1.2).toDouble(),
      attackGrowthRate: (json['attack_growth_rate'] ?? 1.15).toDouble(),
      defenseGrowthRate: (json['defense_growth_rate'] ?? 1.1).toDouble(),
      skills: skillsList,
      imageUrl: json['image_url'],
      description: json['description'],
      isStarter: json['is_starter'] ?? false,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
      level: json['level'] ?? 1,
      characterClass: json['character_class'] ?? _getClassByElement(json['element']),
    );
  }

  static String _getClassByElement(String? element) {
    switch (element) {
      case 'fire':
      case 'earth':
        return 'Warrior';
      case 'water':
      case 'light':
      case 'dark':
        return 'Mage';
      case 'wind':
        return 'Rogue';
      default:
        return 'Warrior';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rarity': rarity,
        'element': element,
        'base_hp': baseHp,
        'base_attack': baseAttack,
        'base_defense': baseDefense,
        'hp_growth_rate': hpGrowthRate,
        'attack_growth_rate': attackGrowthRate,
        'defense_growth_rate': defenseGrowthRate,
        'skills': skills.map((skill) => skill.toJson()).toList(),
        'image_url': imageUrl,
        'description': description,
        'is_starter': isStarter,
        'created_at': createdAt.toIso8601String(),
        if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
        'level': level,
        'character_class': characterClass,
      };

  
  
  // レベルに応じたステータス計算
  int calculateHp(int level) {
    return (baseHp * pow(hpGrowthRate, level - 1)).floor();
  }

  int calculateAttack(int level) {
    return (baseAttack * pow(attackGrowthRate, level - 1)).floor();
  }

  int calculateDefense(int level) {
    return (baseDefense * pow(defenseGrowthRate, level - 1)).floor();
  }
  

  Character copyWith({
    String? id,
    String? name,
    String? rarity,
    String? element,
    int? baseHp,
    int? baseAttack,
    int? baseDefense,
    double? hpGrowthRate,
    double? attackGrowthRate,
    double? defenseGrowthRate,
    List<CharacterSkill>? skills,
    String? imageUrl,
    String? description,
    bool? isStarter,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Character(
      id: id ?? this.id,
      name: name ?? this.name,
      rarity: rarity ?? this.rarity,
      element: element ?? this.element,
      baseHp: baseHp ?? this.baseHp,
      baseAttack: baseAttack ?? this.baseAttack,
      baseDefense: baseDefense ?? this.baseDefense,
      hpGrowthRate: hpGrowthRate ?? this.hpGrowthRate,
      attackGrowthRate: attackGrowthRate ?? this.attackGrowthRate,
      defenseGrowthRate: defenseGrowthRate ?? this.defenseGrowthRate,
      skills: skills ?? this.skills,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      isStarter: isStarter ?? this.isStarter,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SkillLevels {
  final int skill1;
  final int skill2;
  final int skill3;

  SkillLevels({
    this.skill1 = 1,
    this.skill2 = 1,
    this.skill3 = 1,
  });

  factory SkillLevels.fromJson(Map<String, dynamic> json) => SkillLevels(
        skill1: json['skill1'] ?? 1,
        skill2: json['skill2'] ?? 1,
        skill3: json['skill3'] ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'skill1': skill1,
        'skill2': skill2,
        'skill3': skill3,
      };
}

class UserCharacter {
  final String id;
  final String userId;
  final String characterId;
  final String name;
  final String? description;
  final int rarity;
  final int level;
  final int experience;
  final int attack;
  final int defense;
  final int hp;
  final String? element;
  final bool isMain;
  final Map<String, dynamic>? pixelArtConfig;
  final DateTime? obtainedAt;

  UserCharacter({
    required this.id,
    required this.userId,
    required this.characterId,
    required this.name,
    this.description,
    required this.rarity,
    this.level = 1,
    this.experience = 0,
    required this.attack,
    required this.defense,
    required this.hp,
    this.element,
    this.isMain = false,
    this.pixelArtConfig,
    this.obtainedAt,
  });

  factory UserCharacter.fromJson(Map<String, dynamic> json) {
    return UserCharacter(
      id: json['id'],
      userId: json['user_id'] ?? '',
      characterId: json['character_id'] ?? '',
      name: json['name'] ?? 'Unknown',
      description: json['description'],
      rarity: json['rarity'] ?? 1,
      level: json['level'] ?? 1,
      experience: json['experience'] ?? 0,
      attack: json['attack'] ?? 100,
      defense: json['defense'] ?? 100,
      hp: json['hp'] ?? 1000,
      element: json['element'],
      isMain: json['is_main'] ?? false,
      pixelArtConfig: json['pixel_art_config'],
      obtainedAt: json['obtained_at'] != null 
          ? DateTime.parse(json['obtained_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'character_id': characterId,
        'name': name,
        'description': description,
        'rarity': rarity,
        'level': level,
        'experience': experience,
        'attack': attack,
        'defense': defense,
        'hp': hp,
        'element': element,
        'is_main': isMain,
        'pixel_art_config': pixelArtConfig,
        if (obtainedAt != null) 'obtained_at': obtainedAt!.toIso8601String(),
      };
}

// ガチャ関連のクラス
class GachaPool {
  final String id;
  final String poolName;
  final String poolType;
  final String description;
  final String costType;
  final int singleCost;
  final int multiCost;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;

  GachaPool({
    required this.id,
    required this.poolName,
    required this.poolType,
    required this.description,
    required this.costType,
    required this.singleCost,
    required this.multiCost,
    required this.isActive,
    this.startDate,
    this.endDate,
    required this.createdAt,
  });

  factory GachaPool.fromJson(Map<String, dynamic> json) {
    return GachaPool(
      id: json['id'],
      poolName: json['pool_name'],
      poolType: json['pool_type'],
      description: json['description'] ?? '',
      costType: json['cost_type'],
      singleCost: json['single_cost'],
      multiCost: json['multi_cost'],
      isActive: json['is_active'] ?? true,
      startDate: json['start_date'] != null 
          ? DateTime.parse(json['start_date'])
          : null,
      endDate: json['end_date'] != null
          ? DateTime.parse(json['end_date'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'pool_name': poolName,
        'pool_type': poolType,
        'description': description,
        'cost_type': costType,
        'single_cost': singleCost,
        'multi_cost': multiCost,
        'is_active': isActive,
        if (startDate != null) 'start_date': startDate!.toIso8601String(),
        if (endDate != null) 'end_date': endDate!.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };
}

class GachaResult {
  final String characterId;
  final String characterName;
  final int rarity;
  final bool isNew;

  GachaResult({
    required this.characterId,
    required this.characterName,
    required this.rarity,
    required this.isNew,
  });

  factory GachaResult.fromJson(Map<String, dynamic> json) {
    return GachaResult(
      characterId: json['character_id'],
      characterName: json['character_name'],
      rarity: json['rarity'] ?? 1,
      isNew: json['is_new'] ?? false,
    );
  }
}