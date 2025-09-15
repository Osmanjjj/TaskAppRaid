import 'package:flutter/material.dart';
import '../models/character.dart';

class CharacterCardWidget extends StatelessWidget {
  final UserCharacter userCharacter;
  final bool isActive;
  final VoidCallback? onTap;

  const CharacterCardWidget({
    super.key,
    required this.userCharacter,
    this.isActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: isActive ? 6 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isActive ? _getRarityColor(userCharacter.rarity) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _getRarityColor(userCharacter.rarity).withOpacity(0.05),
                Colors.white,
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Character Avatar
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _getRarityColor(userCharacter.rarity).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _getRarityColor(userCharacter.rarity).withOpacity(0.5),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      userCharacter.name.substring(0, 1),
                      style: const TextStyle(fontSize: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                
                // Character Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              userCharacter.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getRarityColor(userCharacter.rarity),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _getRarityText(userCharacter.rarity),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lv.${userCharacter.level}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildMiniStat(Icons.favorite, userCharacter.hp, Colors.red),
                          const SizedBox(width: 12),
                          _buildMiniStat(Icons.flash_on, userCharacter.attack, Colors.orange),
                          const SizedBox(width: 12),
                          _buildMiniStat(Icons.shield, userCharacter.defense, Colors.blue),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Active Indicator
                if (isActive)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, int value, Color color) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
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