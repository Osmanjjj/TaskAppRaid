import 'package:flutter/material.dart';
import '../models/character.dart';
import '../services/character_service.dart';

class CharacterSelectionScreen extends StatefulWidget {
  const CharacterSelectionScreen({super.key});

  @override
  State<CharacterSelectionScreen> createState() => _CharacterSelectionScreenState();
}

class _CharacterSelectionScreenState extends State<CharacterSelectionScreen> {
  List<Character> _starterCharacters = [];
  Character? _selectedCharacter;
  bool _isLoading = true;
  bool _isSelecting = false;

  @override
  void initState() {
    super.initState();
    _loadStarterCharacters();
  }

  Future<void> _loadStarterCharacters() async {
    final characters = await CharacterService.getStarterCharacters();
    setState(() {
      _starterCharacters = characters;
      if (characters.isNotEmpty) {
        _selectedCharacter = characters.first;
      }
      _isLoading = false;
    });
  }

  Future<void> _selectCharacter() async {
    if (_selectedCharacter == null) return;

    setState(() {
      _isSelecting = true;
    });

    final success = await CharacterService.selectStarterCharacter(
      _selectedCharacter!.id,
    );

    if (mounted) {
      if (success) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSelecting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('キャラクター選択に失敗しました'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text('スターターキャラクター選択'),
        backgroundColor: Colors.purple,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: const Text(
                    '冒険を共にするパートナーを選ぼう！',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    onPageChanged: (index) {
                      setState(() {
                        _selectedCharacter = _starterCharacters[index];
                      });
                    },
                    itemCount: _starterCharacters.length,
                    itemBuilder: (context, index) {
                      final character = _starterCharacters[index];
                      final isSelected = character.id == _selectedCharacter?.id;
                      
                      return AnimatedScale(
                        scale: isSelected ? 1.0 : 0.9,
                        duration: const Duration(milliseconds: 300),
                        child: _buildCharacterCard(character, isSelected),
                      );
                    },
                  ),
                ),
                _buildSelectionButton(),
              ],
            ),
    );
  }

  Widget _buildCharacterCard(Character character, bool isSelected) {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? Colors.purple : Colors.grey,
          width: isSelected ? 3 : 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(character.rarityColor).withOpacity(0.3),
            Colors.grey[850]!,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // キャラクターアイコン
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Color(character.rarityColor),
                width: 3,
              ),
              color: Colors.grey[800],
            ),
            child: Center(
              child: Text(
                character.elementEmoji,
                style: const TextStyle(fontSize: 60),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // キャラクター名
          Text(
            character.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          // 属性
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _getElementColor(character.element ?? ''),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _getElementName(character.element ?? ''),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // 説明
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              character.description ?? '',
              style: TextStyle(
                color: Colors.grey[300],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          // ステータス
          _buildStatRow('HP', character.baseHp, Colors.red),
          _buildStatRow('攻撃力', character.baseAttack, Colors.orange),
          _buildStatRow('防御力', character.baseDefense, Colors.blue),
          const SizedBox(height: 20),
          // スキル
          if (character.skills.isNotEmpty) ...[
            Text(
              'スキル',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 8),
            ...character.skills.take(3).map((skill) => 
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 20),
                child: Row(
                  children: [
                    Icon(
                      _getSkillIcon(skill.skillType),
                      size: 16,
                      color: Colors.purple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        skill.name,
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: value / 200.0, // 最大値200として表示
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 30,
            child: Text(
              value.toString(),
              style: TextStyle(
                color: Colors.grey[300],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isSelecting ? null : _selectCharacter,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSelecting
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
                  '${_selectedCharacter?.name ?? ''}を選択',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }

  Color _getElementColor(String element) {
    switch (element) {
      case 'fire':
        return Colors.red;
      case 'water':
        return Colors.blue;
      case 'earth':
        return Colors.brown;
      case 'wind':
        return Colors.green;
      case 'light':
        return Colors.yellow;
      case 'dark':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getElementName(String element) {
    switch (element) {
      case 'fire':
        return '火属性';
      case 'water':
        return '水属性';
      case 'earth':
        return '地属性';
      case 'wind':
        return '風属性';
      case 'light':
        return '光属性';
      case 'dark':
        return '闇属性';
      default:
        return '無属性';
    }
  }

  IconData _getSkillIcon(String skillType) {
    switch (skillType) {
      case 'attack':
        return Icons.flash_on;
      case 'defense':
        return Icons.shield;
      case 'support':
        return Icons.favorite;
      case 'heal':
        return Icons.healing;
      default:
        return Icons.star;
    }
  }
}