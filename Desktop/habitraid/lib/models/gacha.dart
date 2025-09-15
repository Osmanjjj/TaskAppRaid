import 'character.dart';

class GachaPoolItem {
  final String id;
  final String poolId;
  final String characterId;
  final int weight; // Probability weight
  final bool isFeatured;

  // Related objects (not from database directly)
  final Character? character;

  GachaPoolItem({
    required this.id,
    required this.poolId,
    required this.characterId,
    required this.weight,
    this.isFeatured = false,
    this.character,
  });

  factory GachaPoolItem.fromJson(Map<String, dynamic> json) => GachaPoolItem(
        id: json['id'],
        poolId: json['pool_id'],
        characterId: json['character_id'],
        weight: json['weight'],
        isFeatured: json['is_featured'] ?? false,
        character: json['character'] != null
            ? Character.fromJson(json['character'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'pool_id': poolId,
        'character_id': characterId,
        'weight': weight,
        'is_featured': isFeatured,
      };

  GachaPoolItem copyWith({
    String? id,
    String? poolId,
    String? characterId,
    int? weight,
    bool? isFeatured,
    Character? character,
  }) {
    return GachaPoolItem(
      id: id ?? this.id,
      poolId: poolId ?? this.poolId,
      characterId: characterId ?? this.characterId,
      weight: weight ?? this.weight,
      isFeatured: isFeatured ?? this.isFeatured,
      character: character ?? this.character,
    );
  }

  // Get character name
  String get characterName => character?.name ?? 'Unknown Character';

  // Get character rarity
  String get characterRarity => character?.rarity ?? 'N';
}

class GachaPool {
  final String id;
  final String name;
  final String? description;
  final String costType; // 'blue', 'green', 'gold', 'rainbow'
  final int singleCost;
  final int multiCost; // Cost for 10-pull
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;

  // Related objects (not from database directly)
  final List<GachaPoolItem>? items;

  GachaPool({
    required this.id,
    required this.name,
    this.description,
    required this.costType,
    required this.singleCost,
    required this.multiCost,
    this.isActive = true,
    this.startDate,
    this.endDate,
    required this.createdAt,
    this.items,
  });

  factory GachaPool.fromJson(Map<String, dynamic> json) => GachaPool(
        id: json['id'],
        name: json['name'],
        description: json['description'],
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
        items: json['items'] != null
            ? (json['items'] as List)
                .map((item) => GachaPoolItem.fromJson(item))
                .toList()
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'cost_type': costType,
        'single_cost': singleCost,
        'multi_cost': multiCost,
        'is_active': isActive,
        'start_date': startDate?.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  GachaPool copyWith({
    String? id,
    String? name,
    String? description,
    String? costType,
    int? singleCost,
    int? multiCost,
    bool? isActive,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    List<GachaPoolItem>? items,
  }) {
    return GachaPool(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      costType: costType ?? this.costType,
      singleCost: singleCost ?? this.singleCost,
      multiCost: multiCost ?? this.multiCost,
      isActive: isActive ?? this.isActive,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }

  // Check if pool is currently available
  bool get isAvailable {
    if (!isActive) return false;
    
    final now = DateTime.now();
    
    if (startDate != null && now.isBefore(startDate!)) return false;
    if (endDate != null && now.isAfter(endDate!)) return false;
    
    return true;
  }

  // Get crystal type display name
  String get costTypeDisplayName {
    switch (costType.toLowerCase()) {
      case 'blue':
        return 'Blue Crystal';
      case 'green':
        return 'Green Crystal';
      case 'gold':
        return 'Gold Crystal';
      case 'rainbow':
        return 'Rainbow Crystal';
      default:
        return costType;
    }
  }

  // Calculate savings for multi-pull
  int get multiPullSavings => (singleCost * 10) - multiCost;

  // Get savings percentage for multi-pull
  double get multiPullSavingsPercentage =>
      multiPullSavings / (singleCost * 10) * 100;

  // Get remaining time if pool has end date
  Duration? get remainingTime {
    if (endDate == null) return null;
    
    final now = DateTime.now();
    if (now.isAfter(endDate!)) return Duration.zero;
    
    return endDate!.difference(now);
  }

  // Get total weight of all items
  int get totalWeight => items?.fold(0, (sum, item) => sum + item.weight) ?? 0;

  // Get featured items
  List<GachaPoolItem> get featuredItems =>
      items?.where((item) => item.isFeatured).toList() ?? [];

  // Get items by rarity
  List<GachaPoolItem> getItemsByRarity(String rarity) {
    return items
            ?.where((item) => item.character?.rarity == rarity)
            .toList() ??
        [];
  }
}

class GachaHistory {
  final String id;
  final String userId;
  final String poolId;
  final String characterId;
  final bool isNew; // Whether this character was new to the user
  final DateTime createdAt;

  // Related objects (not from database directly)
  final GachaPool? pool;
  final Character? character;

  GachaHistory({
    required this.id,
    required this.userId,
    required this.poolId,
    required this.characterId,
    this.isNew = false,
    required this.createdAt,
    this.pool,
    this.character,
  });

  factory GachaHistory.fromJson(Map<String, dynamic> json) => GachaHistory(
        id: json['id'],
        userId: json['user_id'],
        poolId: json['pool_id'],
        characterId: json['character_id'],
        isNew: json['is_new'] ?? false,
        createdAt: DateTime.parse(json['created_at']),
        pool: json['pool'] != null ? GachaPool.fromJson(json['pool']) : null,
        character: json['character'] != null
            ? Character.fromJson(json['character'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'pool_id': poolId,
        'character_id': characterId,
        'is_new': isNew,
        'created_at': createdAt.toIso8601String(),
      };

  GachaHistory copyWith({
    String? id,
    String? userId,
    String? poolId,
    String? characterId,
    bool? isNew,
    DateTime? createdAt,
    GachaPool? pool,
    Character? character,
  }) {
    return GachaHistory(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      poolId: poolId ?? this.poolId,
      characterId: characterId ?? this.characterId,
      isNew: isNew ?? this.isNew,
      createdAt: createdAt ?? this.createdAt,
      pool: pool ?? this.pool,
      character: character ?? this.character,
    );
  }

  // Get character name
  String get characterName => character?.name ?? 'Unknown Character';

  // Get character rarity
  String get characterRarity => character?.rarity ?? 'N';

  // Get pool name
  String get poolName => pool?.name ?? 'Unknown Pool';

  // Get time since pull
  Duration get timeSincePull => DateTime.now().difference(createdAt);

  // Format time since pull
  String get formattedTimeSincePull {
    final duration = timeSincePull;
    
    if (duration.inDays > 0) {
      return '${duration.inDays}d ago';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ago';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// Gacha result for when performing a pull
class GachaResult {
  final List<GachaHistory> results;
  final String poolId;
  final String userId;
  final int totalCost;
  final String costType;

  GachaResult({
    required this.results,
    required this.poolId,
    required this.userId,
    required this.totalCost,
    required this.costType,
  });

  factory GachaResult.fromJson(Map<String, dynamic> json) => GachaResult(
        results: (json['results'] as List)
            .map((result) => GachaHistory.fromJson(result))
            .toList(),
        poolId: json['pool_id'],
        userId: json['user_id'],
        totalCost: json['total_cost'],
        costType: json['cost_type'],
      );

  Map<String, dynamic> toJson() => {
        'results': results.map((result) => result.toJson()).toList(),
        'pool_id': poolId,
        'user_id': userId,
        'total_cost': totalCost,
        'cost_type': costType,
      };

  // Get number of new characters obtained
  int get newCharacterCount => results.where((result) => result.isNew).length;

  // Get results by rarity
  List<GachaHistory> getResultsByRarity(String rarity) {
    return results.where((result) => result.characterRarity == rarity).toList();
  }

  // Get highest rarity obtained
  String get highestRarity {
    final rarities = ['SSR', 'SR', 'R', 'N'];
    
    for (final rarity in rarities) {
      if (results.any((result) => result.characterRarity == rarity)) {
        return rarity;
      }
    }
    
    return 'N';
  }

  // Check if any SSR was obtained
  bool get hasSSR => results.any((result) => result.characterRarity == 'SSR');

  // Check if any SR was obtained  
  bool get hasSR => results.any((result) => result.characterRarity == 'SR');

  // Get rarity summary
  Map<String, int> get raritySummary {
    final summary = <String, int>{};
    
    for (final result in results) {
      final rarity = result.characterRarity;
      summary[rarity] = (summary[rarity] ?? 0) + 1;
    }
    
    return summary;
  }
}