import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PremiumCharacterWidget extends StatefulWidget {
  final String characterName;
  final int level;
  final String characterClass;
  final Map<String, dynamic>? equipment;
  final bool isAnimated;

  const PremiumCharacterWidget({
    Key? key,
    required this.characterName,
    required this.level,
    required this.characterClass,
    this.equipment,
    this.isAnimated = true,
  }) : super(key: key);

  @override
  State<PremiumCharacterWidget> createState() => _PremiumCharacterWidgetState();
}

class _PremiumCharacterWidgetState extends State<PremiumCharacterWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.purple.shade900,
            Colors.blue.shade900,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withOpacity(0.3),
                      Colors.purple.withOpacity(0.1),
                    ],
                  ),
                ),
              ),
              _buildCharacterAvatar(),
              if (widget.isAnimated)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.yellowAccent,
                        width: 2,
                      ),
                    ),
                  ).animate(
                    onPlay: (controller) => controller.repeat(),
                  ).scale(
                    duration: 2.seconds,
                    begin: const Offset(1, 1),
                    end: const Offset(1.2, 1.2),
                  ).fadeOut(
                    duration: 2.seconds,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            widget.characterName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            'Lv.${widget.level} ${widget.characterClass}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          if (widget.equipment != null) ...[
            const SizedBox(height: 8),
            _buildEquipmentRow(),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).scale(
      begin: const Offset(0.8, 0.8),
      end: const Offset(1, 1),
      duration: 400.ms,
    );
  }

  Widget _buildCharacterAvatar() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getClassColors(),
        ),
        border: Border.all(
          color: Colors.white,
          width: 3,
        ),
      ),
      child: Center(
        child: Icon(
          _getClassIcon(),
          size: 50,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildEquipmentRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.equipment?['weapon'] != null)
          _buildEquipmentIcon(Icons.flash_on, 'weapon'),
        if (widget.equipment?['armor'] != null)
          _buildEquipmentIcon(Icons.shield, 'armor'),
        if (widget.equipment?['accessory'] != null)
          _buildEquipmentIcon(Icons.star, 'accessory'),
      ],
    );
  }

  Widget _buildEquipmentIcon(IconData icon, String type) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        size: 20,
        color: _getEquipmentColor(widget.equipment![type]['rarity']),
      ),
    );
  }

  List<Color> _getClassColors() {
    switch (widget.characterClass.toLowerCase()) {
      case 'warrior':
        return [Colors.red.shade600, Colors.orange.shade600];
      case 'mage':
        return [Colors.blue.shade600, Colors.purple.shade600];
      case 'healer':
        return [Colors.green.shade400, Colors.teal.shade400];
      case 'ranger':
        return [Colors.green.shade700, Colors.brown.shade600];
      default:
        return [Colors.grey.shade600, Colors.grey.shade800];
    }
  }

  IconData _getClassIcon() {
    switch (widget.characterClass.toLowerCase()) {
      case 'warrior':
        return Icons.security;
      case 'mage':
        return Icons.auto_awesome;
      case 'healer':
        return Icons.favorite;
      case 'ranger':
        return Icons.track_changes;
      default:
        return Icons.person;
    }
  }

  Color _getEquipmentColor(String? rarity) {
    switch (rarity?.toLowerCase()) {
      case 'legendary':
        return Colors.orange;
      case 'epic':
        return Colors.purple;
      case 'rare':
        return Colors.blue;
      case 'common':
        return Colors.grey;
      default:
        return Colors.white;
    }
  }
}