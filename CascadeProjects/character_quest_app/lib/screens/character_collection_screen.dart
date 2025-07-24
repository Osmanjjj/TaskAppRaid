import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/character_provider.dart';
import '../services/gacha_service.dart';
import '../models/item.dart';
import '../models/collectible_character.dart';
import '../widgets/character_card_widget.dart';

class CharacterCollectionScreen extends StatefulWidget {
  const CharacterCollectionScreen({super.key});

  @override
  State<CharacterCollectionScreen> createState() => _CharacterCollectionScreenState();
}

class _CharacterCollectionScreenState extends State<CharacterCollectionScreen> {
  final _gachaService = GachaService();
  Map<String, dynamic> _collection = {'owned_items': [], 'all_items': []};
  String? _characterId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCollection();
  }

  Future<void> _loadCollection() async {
    final characterProvider = Provider.of<CharacterProvider>(context, listen: false);
    if (characterProvider.character != null) {
      setState(() {
        _characterId = characterProvider.character!.id;
      });
      
      try {
        final collection = await _gachaService.getCharacterCollection(
          _characterId!,
          itemType: ItemType.avatar, // Characters are stored as avatar type
        );
        
        // Filter only characters
        final allItems = collection['all_items'] as List<dynamic>? ?? [];
        final ownedItems = collection['owned_items'] as List<dynamic>? ?? [];
        
        final characterItems = allItems.where((item) {
          try {
            final itemData = Item.fromJson(item);
            return itemData.isCharacter;
          } catch (e) {
            print('Error parsing item: $e');
            return false;
          }
        }).toList();
        
        final ownedCharacters = ownedItems.where((item) {
          try {
            final itemData = Item.fromJson(item['item'] ?? item);
            return itemData.isCharacter;
          } catch (e) {
            print('Error parsing owned item: $e');
            return false;
          }
        }).toList();
        
        if (mounted) {
          setState(() {
            _collection = {
              'all_items': characterItems,
              'owned_items': ownedCharacters,
            };
            _isLoading = false;
          });
        }
      } catch (e) {
        print('Error loading character collection: $e');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('キャラクターコレクション'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCollection,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildCharacterGrid(),
    );
  }

  Widget _buildCharacterGrid() {
    final allCharacters = _collection['all_items'] as List<dynamic>? ?? [];
    final ownedCharacters = _collection['owned_items'] as List<dynamic>? ?? [];
    
    if (allCharacters.isEmpty) {
      return const Center(
        child: Text('キャラクターデータがありません'),
      );
    }

    // Group characters by rarity
    final Map<ItemRarity, List<Item>> charactersByRarity = {};
    for (final itemData in allCharacters) {
      try {
        final item = Item.fromJson(itemData);
        if (!charactersByRarity.containsKey(item.rarity)) {
          charactersByRarity[item.rarity] = [];
        }
        charactersByRarity[item.rarity]!.add(item);
      } catch (e) {
        print('Error parsing character in grid: $e');
      }
    }

    // Sort rarities
    final sortedRarities = [
      ItemRarity.legendary,
      ItemRarity.epic,
      ItemRarity.rare,
      ItemRarity.common,
    ];

    return CustomScrollView(
      slivers: [
        // Collection stats
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      '${ownedCharacters.length} / ${allCharacters.length}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'キャラクター収集率',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: allCharacters.isNotEmpty
                          ? ownedCharacters.length / allCharacters.length
                          : 0,
                      minHeight: 8,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getProgressColor(ownedCharacters.length / allCharacters.length),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        
        // Characters by rarity
        ...sortedRarities.where((rarity) => charactersByRarity.containsKey(rarity)).map((rarity) {
          final characters = charactersByRarity[rarity]!;
          return SliverMainAxisGroup(
            slivers: [
              SliverAppBar(
                pinned: false,
                floating: false,
                backgroundColor: Colors.transparent,
                elevation: 0,
                toolbarHeight: 40,
                title: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _getRarityColor(rarity),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getRarityName(rarity),
                      style: TextStyle(
                        color: _getRarityColor(rarity),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${characters.length})',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.7,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final character = characters[index];
                      final isOwned = ownedCharacters.any((owned) {
                        final ownedItem = owned['item'] ?? owned;
                        return ownedItem['id'] == character.id;
                      });
                      
                      return CharacterCardWidget(
                        characterItem: character,
                        isOwned: isOwned,
                        isActive: false, // TODO: Implement active companion check
                        onTap: () => _showCharacterDetails(character, isOwned),
                      );
                    },
                    childCount: characters.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 16),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  Color _getRarityColor(ItemRarity rarity) {
    switch (rarity) {
      case ItemRarity.legendary:
        return Colors.amber;
      case ItemRarity.epic:
        return Colors.purple;
      case ItemRarity.rare:
        return Colors.blue;
      case ItemRarity.common:
      default:
        return Colors.grey;
    }
  }

  String _getRarityName(ItemRarity rarity) {
    switch (rarity) {
      case ItemRarity.legendary:
        return 'レジェンダリー';
      case ItemRarity.epic:
        return 'エピック';
      case ItemRarity.rare:
        return 'レア';
      case ItemRarity.common:
      default:
        return 'コモン';
    }
  }

  Color _getProgressColor(double progress) {
    if (progress >= 1.0) return Colors.amber;
    if (progress >= 0.75) return Colors.green;
    if (progress >= 0.5) return Colors.blue;
    if (progress >= 0.25) return Colors.orange;
    return Colors.red;
  }

  void _showCharacterDetails(Item character, bool isOwned) {
    final stats = character.characterStats != null
        ? CharacterStats.fromJson(character.characterStats!)
        : null;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Character image header
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: character.rarityColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: CharacterCardWidget(
                        characterItem: character,
                        isOwned: isOwned,
                        isActive: false,
                      ),
                    ),
                    if (!isOwned)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Character info
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        character.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: character.rarityColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          character.rarityText,
                          style: TextStyle(
                            color: character.rarityColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (character.description != null) ...[
                        Text(
                          character.description!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (stats != null && isOwned) ...[
                        Text(
                          'ステータス',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildStatRow('HP', stats.hp, Colors.red, Icons.favorite),
                        _buildStatRow('攻撃力', stats.atk, Colors.orange, Icons.flash_on),
                        _buildStatRow('防御力', stats.def, Colors.blue, Icons.shield),
                        _buildStatRow('素早さ', stats.speed, Colors.green, Icons.speed),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amber),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.auto_awesome, color: Colors.amber),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'スキル',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber,
                                      ),
                                    ),
                                    Text(stats.skill),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!isOwned) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.lock, color: Colors.grey[600]),
                              const SizedBox(width: 8),
                              Text(
                                'ガチャで獲得できます',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              // Actions
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isOwned) ...[
                      TextButton(
                        onPressed: () {
                          // TODO: Implement companion selection
                          Navigator.of(context).pop();
                        },
                        child: const Text('仲間にする'),
                      ),
                      const SizedBox(width: 8),
                    ],
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('閉じる'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, int value, Color color, IconData icon) {
    final maxValue = 100;
    final percentage = (value / maxValue).clamp(0.0, 1.0);
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(label),
          ),
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 20,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: percentage,
                  child: Container(
                    height: 20,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            child: Text(
              value.toString(),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}