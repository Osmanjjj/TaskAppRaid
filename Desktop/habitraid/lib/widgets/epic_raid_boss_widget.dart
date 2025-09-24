import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math' as math;

class EpicRaidBossWidget extends StatefulWidget {
  final String bossName;
  final int currentHp;
  final int maxHp;
  final String difficulty;
  final String imageUrl;
  final bool isActive;

  const EpicRaidBossWidget({
    Key? key,
    required this.bossName,
    required this.currentHp,
    required this.maxHp,
    required this.difficulty,
    this.imageUrl = '',
    this.isActive = true,
  }) : super(key: key);

  @override
  State<EpicRaidBossWidget> createState() => _EpicRaidBossWidgetState();
}

class _EpicRaidBossWidgetState extends State<EpicRaidBossWidget>
    with TickerProviderStateMixin {
  late AnimationController _floatController;
  late AnimationController _pulseController;
  late AnimationController _damageController;
  
  bool _showDamage = false;
  int _damageAmount = 0;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _damageController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pulseController.dispose();
    _damageController.dispose();
    super.dispose();
  }

  void showDamage(int damage) {
    setState(() {
      _showDamage = true;
      _damageAmount = damage;
    });
    _damageController.forward(from: 0).then((_) {
      setState(() {
        _showDamage = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final hpPercentage = widget.currentHp / widget.maxHp;
    
    return Container(
      height: 300,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _getDifficultyColor().withOpacity(0.3),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Boss Background Aura
          if (widget.isActive)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Container(
                  width: 200 + (_pulseController.value * 20),
                  height: 200 + (_pulseController.value * 20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _getDifficultyColor().withOpacity(0.3 * _pulseController.value),
                        Colors.transparent,
                      ],
                    ),
                  ),
                );
              },
            ),
          
          // Boss Image
          AnimatedBuilder(
            animation: _floatController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, math.sin(_floatController.value * math.pi * 2) * 10),
                child: _buildBossImage(),
              );
            },
          ),
          
          // Damage Number
          if (_showDamage)
            Positioned(
              top: 50,
              child: AnimatedBuilder(
                animation: _damageController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, -50 * _damageController.value),
                    child: Opacity(
                      opacity: 1 - _damageController.value,
                      child: Text(
                        '-$_damageAmount',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.yellow,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 10,
                              offset: const Offset(2, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          
          // Boss Info
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Text(
                  widget.bossName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 10,
                        offset: Offset(2, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _buildDifficultyBadge(),
                const SizedBox(height: 12),
                _buildHpBar(hpPercentage),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).scale(
      begin: const Offset(0.8, 0.8),
      end: const Offset(1, 1),
      duration: 400.ms,
    );
  }

  Widget _buildBossImage() {
    return Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getDifficultyColor(),
            _getDifficultyColor().withOpacity(0.5),
          ],
        ),
        border: Border.all(
          color: _getDifficultyColor(),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: _getDifficultyColor().withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Icon(
        _getBossIcon(),
        size: 80,
        color: Colors.white,
      ),
    );
  }

  Widget _buildDifficultyBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _getDifficultyColor(),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getDifficultyColor().withOpacity(0.5),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Text(
        widget.difficulty.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildHpBar(double percentage) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              height: 20,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              height: 20,
              width: MediaQuery.of(context).size.width * percentage * 0.8,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _getHpBarColors(percentage),
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: _getHpBarColors(percentage).first.withOpacity(0.5),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${widget.currentHp} / ${widget.maxHp} HP',
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Color _getDifficultyColor() {
    switch (widget.difficulty.toLowerCase()) {
      case 'legendary':
        return Colors.orange;
      case 'epic':
        return Colors.purple;
      case 'hard':
        return Colors.red;
      case 'normal':
        return Colors.blue;
      case 'easy':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getBossIcon() {
    switch (widget.difficulty.toLowerCase()) {
      case 'legendary':
        return Icons.whatshot;
      case 'epic':
        return Icons.star;
      case 'hard':
        return Icons.dangerous;
      case 'normal':
        return Icons.sports_mma;
      case 'easy':
        return Icons.pest_control;
      default:
        return Icons.help;
    }
  }

  List<Color> _getHpBarColors(double percentage) {
    if (percentage > 0.6) {
      return [Colors.green, Colors.lightGreen];
    } else if (percentage > 0.3) {
      return [Colors.yellow, Colors.orange];
    } else {
      return [Colors.red, Colors.deepOrange];
    }
  }
}