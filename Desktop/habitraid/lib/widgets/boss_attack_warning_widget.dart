import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../services/raid_boss_attack_service.dart';
import '../services/sound_manager.dart';

class BossAttackWarningWidget extends StatefulWidget {
  const BossAttackWarningWidget({Key? key}) : super(key: key);

  @override
  State<BossAttackWarningWidget> createState() => _BossAttackWarningWidgetState();
}

class _BossAttackWarningWidgetState extends State<BossAttackWarningWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late AnimationController _warningController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<Color?> _warningColorAnimation;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }
  
  void _initializeAnimations() {
    // パルスアニメーション
    _pulseController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    // 回転アニメーション
    _rotationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
    
    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));
    
    // 警告色アニメーション
    _warningController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);
    
    _warningColorAnimation = ColorTween(
      begin: Colors.red.withOpacity(0.3),
      end: Colors.red.withOpacity(0.8),
    ).animate(CurvedAnimation(
      parent: _warningController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  Widget build(BuildContext context) {
    return Consumer<RaidBossAttackService>(
      builder: (context, bossService, child) {
        if (!bossService.isCharging || bossService.nextAttack == null) {
          return const SizedBox.shrink();
        }
        
        final attack = bossService.nextAttack!;
        final timeRemaining = bossService.chargeTimeRemaining;
        
        return AnimatedBuilder(
          animation: Listenable.merge([
            _pulseAnimation,
            _rotationAnimation,
            _warningColorAnimation,
          ]),
          builder: (context, child) {
            return Stack(
              children: [
                // 画面全体の警告オーバーレイ
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 1.5,
                          colors: [
                            Colors.transparent,
                            _warningColorAnimation.value!,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                
                // 中央の警告ウィジェット
                Center(
                  child: Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: attack.effectColor,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: attack.effectColor.withOpacity(0.5),
                            blurRadius: 20,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 警告アイコン
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.rotate(
                                angle: _rotationAnimation.value,
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 60,
                                  color: attack.effectColor,
                                ),
                              ),
                              Icon(
                                _getAttackIcon(attack.type),
                                size: 40,
                                color: Colors.white,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // 攻撃名
                          Text(
                            attack.name,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: attack.effectColor,
                              shadows: [
                                Shadow(
                                  color: attack.effectColor.withOpacity(0.8),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          
                          // 説明
                          Text(
                            attack.description,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // カウントダウン
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: timeRemaining <= 1
                                  ? Colors.red
                                  : Colors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              timeRemaining <= 0 ? '発動！' : '$timeRemaining',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          
                          // ターゲット表示（単体攻撃の場合）
                          if (attack.type == AttackType.targeted &&
                              bossService.targetedPlayerId != null)
                            Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.red,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.gps_fixed,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'ターゲット: あなた',
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // 防御ヒント
                Positioned(
                  bottom: 100,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.shield,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _getDefenseHint(attack.type),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  IconData _getAttackIcon(AttackType type) {
    switch (type) {
      case AttackType.areaOfEffect:
        return Icons.scatter_plot;
      case AttackType.targeted:
        return Icons.gps_fixed;
      case AttackType.punishment:
        return Icons.gavel;
      case AttackType.debuff:
        return Icons.trending_down;
      case AttackType.special:
        return Icons.star;
      case AttackType.timeBomb:
        return Icons.timer;
    }
  }
  
  String _getDefenseHint(AttackType type) {
    switch (type) {
      case AttackType.areaOfEffect:
        return 'シールドを張って防御！';
      case AttackType.targeted:
        return '回避アクションでダメージ軽減！';
      case AttackType.punishment:
        return 'タスクを完了して回避！';
      case AttackType.debuff:
        return '仲間と協力して乗り越えよう！';
      case AttackType.special:
        return '全力で防御態勢を取ろう！';
      case AttackType.timeBomb:
        return '時間内に解除しよう！';
    }
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    _warningController.dispose();
    super.dispose();
  }
}