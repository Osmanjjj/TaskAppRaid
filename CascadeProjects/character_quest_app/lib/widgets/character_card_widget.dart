import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/item.dart';
import '../models/collectible_character.dart';
import 'item_image_widget.dart';

class CharacterCardWidget extends StatelessWidget {
  final Item characterItem;
  final bool isOwned;
  final bool isActive;
  final VoidCallback? onTap;

  const CharacterCardWidget({
    Key? key,
    required this.characterItem,
    this.isOwned = false,
    this.isActive = false,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final stats = characterItem.characterStats != null
        ? CharacterStats.fromJson(characterItem.characterStats!)
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: isActive ? 8 : 2,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: isActive
                ? Border.all(
                    color: characterItem.rarityColor,
                    width: 3,
                  )
                : null,
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  // Character image
                  Expanded(
                    flex: 3,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: characterItem.rarityColor.withOpacity(0.1),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: ItemImageWidget(
                              item: characterItem,
                              size: double.infinity,
                              showRarityGlow: isOwned,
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
                              child: const Center(
                                child: Icon(
                                  Icons.lock,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Character info
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Text(
                            characterItem.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isOwned ? null : Colors.grey[600],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                          if (stats != null && isOwned) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStatIcon(Icons.favorite, stats.hp, Colors.red),
                                _buildStatIcon(Icons.flash_on, stats.atk, Colors.orange),
                                _buildStatIcon(Icons.shield, stats.def, Colors.blue),
                                _buildStatIcon(Icons.speed, stats.speed, Colors.green),
                              ],
                            ),
                          ],
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: characterItem.rarityColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              characterItem.rarityText,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: characterItem.rarityColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (isActive)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.5),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    ),
                  ).animate(
                    onPlay: (controller) => controller.repeat(),
                  ).shimmer(
                    duration: 2000.ms,
                    color: Colors.white.withOpacity(0.3),
                  ),
                ),
            ],
          ),
        ),
      ).animate()
        .fadeIn(duration: 300.ms)
        .scale(begin: const Offset(0.9, 0.9)),
    );
  }

  Widget _buildStatIcon(IconData icon, int value, Color color) {
    return Column(
      children: [
        Icon(icon, size: 14, color: color),
        Text(
          value.toString(),
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}