import 'package:flutter/material.dart';
import '../../models/character.dart';
import '../../services/character_service.dart';
import '../../widgets/character_card_widget.dart';

class CharacterScreen extends StatefulWidget {
  const CharacterScreen({super.key});

  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen> {
  List<UserCharacter> _userCharacters = [];
  UserCharacter? _activeCharacter;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  Future<void> _loadCharacters() async {
    setState(() => _isLoading = true);
    
    try {
      final characters = await CharacterService.getUserCharacters();
      final activeChar = await CharacterService.getActiveCharacter();
      
      if (characters.isEmpty) {
        // Create a starter character if user has none
        final starter = await CharacterService.createStarterCharacter();
        if (starter != null) {
          characters.add(starter);
        }
      }
      
      if (mounted) {
        setState(() {
          _userCharacters = characters;
          _activeCharacter = activeChar ?? (characters.isNotEmpty ? characters.first : null);
        });
      }
    } catch (e) {
      print('Error loading characters: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _setActiveCharacter(UserCharacter character) async {
    final success = await CharacterService.setActiveCharacter(character.id);
    if (success) {
      setState(() {
        _activeCharacter = character;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${character.name}をアクティブにしました'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('キャラクター'),
        backgroundColor: Colors.purple.shade700,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.purple.shade50,
              Colors.indigo.shade50,
            ],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _userCharacters.isEmpty
                ? _buildEmptyState()
                : _buildCharacterList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_outline,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'キャラクターがいません',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _loadCharacters,
            child: const Text('更新'),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterList() {
    return RefreshIndicator(
      onRefresh: _loadCharacters,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Active Character Section
          if (_activeCharacter != null) ...[
            const Text(
              'アクティブキャラクター',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildActiveCharacterCard(_activeCharacter!),
            const SizedBox(height: 24),
          ],
          
          // All Characters Section
          const Text(
            '所持キャラクター',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          
          ...List.generate(_userCharacters.length, (index) {
            final character = _userCharacters[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CharacterCardWidget(
                userCharacter: character,
                isActive: character.id == _activeCharacter?.id,
                onTap: () => _setActiveCharacter(character),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActiveCharacterCard(UserCharacter character) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _getRarityColor(character.rarity),
          width: 2,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _getRarityColor(character.rarity).withOpacity(0.1),
              _getRarityColor(character.rarity).withOpacity(0.05),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Character Avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: _getRarityColor(character.rarity).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _getRarityColor(character.rarity),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      character.name.substring(0, 1),
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: _getRarityColor(character.rarity),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Character Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            character.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getRarityColor(character.rarity),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getRarityText(character.rarity),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lv.${character.level}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Experience Bar
                      LinearProgressIndicator(
                        value: (character.experience % 100) / 100,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getRarityColor(character.rarity),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('HP', character.hp, Icons.favorite, Colors.red),
                _buildStatItem('攻撃', character.attack, Icons.flash_on, Colors.orange),
                _buildStatItem('防御', character.defense, Icons.shield, Colors.blue),
              ],
            ),
            
            // Skills section can be added later when skills are loaded
              const SizedBox(height: 16),
              const Text(
                'スキル',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              // Skills will be loaded from character_skills table
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        character.description ?? '特殊スキルを持つキャラクター',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Color _getRarityColor(int rarity) {
    switch (rarity) {
      case 1:
        return Colors.grey;
      case 2:
        return Colors.green;
      case 3:
        return Colors.blue;
      case 4:
        return Colors.purple;
      case 5:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getRarityText(int rarity) {
    switch (rarity) {
      case 1:
        return 'コモン';
      case 2:
        return 'レア';
      case 3:
        return 'スーパーレア';
      case 4:
        return 'ウルトラレア';
      case 5:
        return 'レジェンド';
      default:
        return '不明';
    }
  }
}