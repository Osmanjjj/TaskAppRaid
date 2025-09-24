import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math' as math;
import 'dart:async';

// プレミアムレイドバトルウィジェット
class PremiumRaidBattleWidget extends StatefulWidget {
  final String bossName;
  final int currentHp;
  final int maxHp;
  final String bossImageUrl;
  final Function(int damage) onAttack;
  final VoidCallback? onVictory;
  final List<PlayerAttack> otherPlayerAttacks; // 他プレイヤーの攻撃
  
  const PremiumRaidBattleWidget({
    Key? key,
    required this.bossName,
    required this.currentHp,
    required this.maxHp,
    required this.bossImageUrl,
    required this.onAttack,
    this.onVictory,
    this.otherPlayerAttacks = const [],
  }) : super(key: key);

  @override
  State<PremiumRaidBattleWidget> createState() => _PremiumRaidBattleWidgetState();
}

class _PremiumRaidBattleWidgetState extends State<PremiumRaidBattleWidget>
    with TickerProviderStateMixin {
  // アニメーションコントローラー
  late AnimationController _bossIdleController;
  late AnimationController _damageFlashController;
  late AnimationController _comboController;
  late AnimationController _ultimateController;
  late AnimationController _victoryController;
  late AnimationController _shakeController;
  
  // バトル状態
  List<FloatingDamage> _floatingDamages = [];
  int _comboCount = 0;
  Timer? _comboTimer;
  bool _isUltimateReady = false;
  int _ultimateCharge = 0;
  bool _isVictory = false;
  int _currentPhase = 1;
  bool _isRageMode = false;
  
  // エフェクト
  List<ParticleEffect> _particles = [];
  List<SlashEffect> _slashEffects = [];
  Timer? _particleTimer;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startParticleSystem();
    _checkBossPhase();
  }
  
  void _initializeAnimations() {
    _bossIdleController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);
    
    _damageFlashController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _comboController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _ultimateController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _victoryController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
  }
  
  void _startParticleSystem() {
    _particleTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) return;
      
      setState(() {
        // エネルギーパーティクル生成
        if (_isRageMode) {
          _particles.add(ParticleEffect(
            position: Offset(
              math.Random().nextDouble() * MediaQuery.of(context).size.width,
              math.Random().nextDouble() * 200 + 100,
            ),
            velocity: Offset(
              (math.Random().nextDouble() - 0.5) * 4,
              -math.Random().nextDouble() * 2 - 1,
            ),
            color: Colors.red,
            size: math.Random().nextDouble() * 3 + 1,
            type: ParticleType.fire,
          ));
        }
        
        // 古いパーティクル削除
        _particles.removeWhere((p) => p.lifetime > 60);
        _floatingDamages.removeWhere((d) => d.lifetime > 120);
        _slashEffects.removeWhere((s) => s.lifetime > 30);
        
        // パーティクル更新
        for (var particle in _particles) {
          particle.update();
        }
        for (var damage in _floatingDamages) {
          damage.update();
        }
        for (var slash in _slashEffects) {
          slash.update();
        }
      });
    });
  }
  
  void _checkBossPhase() {
    final hpPercentage = widget.currentHp / widget.maxHp;
    
    if (hpPercentage <= 0) {
      _triggerVictory();
    } else if (hpPercentage < 0.2 && !_isRageMode) {
      _enterRageMode();
    } else if (hpPercentage < 0.33 && _currentPhase < 3) {
      _changePhase(3);
    } else if (hpPercentage < 0.66 && _currentPhase < 2) {
      _changePhase(2);
    }
  }
  
  void _enterRageMode() {
    setState(() {
      _isRageMode = true;
    });
    HapticFeedback.heavyImpact();
    _showSystemMessage("⚠️ RAGE MODE ACTIVATED ⚠️");
  }
  
  void _changePhase(int newPhase) {
    setState(() {
      _currentPhase = newPhase;
    });
    _showSystemMessage("PHASE $newPhase");
    HapticFeedback.mediumImpact();
  }
  
  void _performNormalAttack() {
    _comboCount++;
    _ultimateCharge = math.min(100, _ultimateCharge + 10);
    
    // コンボタイマーリセット
    _comboTimer?.cancel();
    _comboTimer = Timer(const Duration(seconds: 2), () {
      setState(() {
        _comboCount = 0;
      });
    });
    
    // ダメージ計算
    int baseDamage = 100 + math.Random().nextInt(50);
    double comboMultiplier = 1 + (_comboCount - 1) * 0.15;
    bool isCritical = math.Random().nextDouble() < 0.25;
    int finalDamage = (baseDamage * comboMultiplier * (isCritical ? 2 : 1)).toInt();
    
    // エフェクト生成
    _createAttackEffects(finalDamage, isCritical);
    
    // 振動フィードバック
    HapticFeedback.lightImpact();
    
    // ダメージ適用
    widget.onAttack(finalDamage);
    
    // ボス状態チェック
    _checkBossPhase();
  }
  
  void _performUltimateAttack() {
    if (_ultimateCharge < 100) return;
    
    setState(() {
      _ultimateCharge = 0;
      _isUltimateReady = false;
    });
    
    // 必殺技エフェクト
    _ultimateController.forward(from: 0);
    HapticFeedback.heavyImpact();
    
    // 大ダメージ
    int damage = 1000 + math.Random().nextInt(500);
    _createUltimateEffects(damage);
    
    widget.onAttack(damage);
    _checkBossPhase();
  }
  
  void _createAttackEffects(int damage, bool isCritical) {
    // ダメージ数字
    setState(() {
      _floatingDamages.add(FloatingDamage(
        damage: damage,
        position: Offset(
          MediaQuery.of(context).size.width / 2 + (math.Random().nextDouble() - 0.5) * 100,
          200 + math.Random().nextDouble() * 50,
        ),
        isCritical: isCritical,
        comboCount: _comboCount,
      ));
      
      // スラッシュエフェクト
      _slashEffects.add(SlashEffect(
        position: Offset(
          MediaQuery.of(context).size.width / 2,
          200,
        ),
        angle: math.Random().nextDouble() * math.pi - math.pi / 2,
      ));
    });
    
    // 画面振動
    _shakeController.forward(from: 0);
    
    // ダメージフラッシュ
    _damageFlashController.forward(from: 0);
  }
  
  void _createUltimateEffects(int damage) {
    // 大量のエフェクト生成
    for (int i = 0; i < 10; i++) {
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (!mounted) return;
        setState(() {
          _floatingDamages.add(FloatingDamage(
            damage: damage ~/ 10,
            position: Offset(
              MediaQuery.of(context).size.width / 2 + (math.Random().nextDouble() - 0.5) * 150,
              150 + math.Random().nextDouble() * 100,
            ),
            isCritical: true,
            isUltimate: true,
          ));
        });
      });
    }
    
    // 爆発パーティクル
    for (int i = 0; i < 50; i++) {
      _particles.add(ParticleEffect(
        position: Offset(
          MediaQuery.of(context).size.width / 2,
          200,
        ),
        velocity: Offset(
          (math.Random().nextDouble() - 0.5) * 20,
          (math.Random().nextDouble() - 0.5) * 20,
        ),
        color: Colors.orange,
        size: math.Random().nextDouble() * 5 + 3,
        type: ParticleType.explosion,
      ));
    }
  }
  
  void _triggerVictory() {
    if (_isVictory) return;
    
    setState(() {
      _isVictory = true;
    });
    
    _victoryController.forward();
    HapticFeedback.heavyImpact();
    
    // 勝利エフェクト
    for (int i = 0; i < 100; i++) {
      _particles.add(ParticleEffect(
        position: Offset(
          math.Random().nextDouble() * MediaQuery.of(context).size.width,
          MediaQuery.of(context).size.height,
        ),
        velocity: Offset(
          (math.Random().nextDouble() - 0.5) * 5,
          -math.Random().nextDouble() * 10 - 5,
        ),
        color: [Colors.yellow, Colors.orange, Colors.purple][i % 3],
        size: math.Random().nextDouble() * 4 + 2,
        type: ParticleType.confetti,
      ));
    }
    
    widget.onVictory?.call();
  }
  
  void _showSystemMessage(String message) {
    // システムメッセージ表示（スナックバーなど）
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final shakeOffset = math.sin(_shakeController.value * math.pi * 4) * 5;
        return Transform.translate(
          offset: Offset(shakeOffset, 0),
          child: Stack(
            children: [
              // 背景
              _buildBackground(),
              
              // パーティクルエフェクト
              ..._particles.map((particle) => _buildParticle(particle)),
              
              // ボス本体
              _buildBoss(),
              
              // スラッシュエフェクト
              ..._slashEffects.map((slash) => _buildSlashEffect(slash)),
              
              // ダメージ数字
              ..._floatingDamages.map((damage) => _buildFloatingDamage(damage)),
              
              // UI要素
              _buildUI(),
              
              // 勝利演出
              if (_isVictory) _buildVictoryOverlay(),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.5,
          colors: [
            (_isRageMode ? Colors.red : Colors.purple).shade900.withOpacity(0.5),
            Colors.black,
          ],
        ),
      ),
      child: CustomPaint(
        painter: BattlegroundPainter(
          phase: _currentPhase,
          isRage: _isRageMode,
        ),
        child: Container(),
      ),
    );
  }
  
  Widget _buildBoss() {
    return Positioned(
      top: 100,
      left: 0,
      right: 0,
      child: AnimatedBuilder(
        animation: _bossIdleController,
        builder: (context, child) {
          final scale = 1 + math.sin(_bossIdleController.value * math.pi * 2) * 0.05;
          final rotation = math.sin(_bossIdleController.value * math.pi * 2) * 0.02;
          
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..scale(scale)
              ..rotateZ(rotation),
            child: AnimatedBuilder(
              animation: _damageFlashController,
              builder: (context, child) {
                return ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    Colors.white.withOpacity(_damageFlashController.value * 0.5),
                    BlendMode.additive,
                  ),
                  child: _buildBossVisual(),
                );
              },
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildBossVisual() {
    return Container(
      width: 250,
      height: 250,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (_isRageMode ? Colors.red : Colors.purple).withOpacity(0.5),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // オーラエフェクト
          if (_isRageMode)
            Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.transparent,
                    Colors.red.withOpacity(0.3),
                    Colors.orange.withOpacity(0.5),
                  ],
                ),
              ),
            ).animate(onPlay: (controller) => controller.repeat())
              .rotate(duration: 3.seconds)
              .shimmer(duration: 2.seconds),
          
          // ボスイメージ
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.purple.shade800,
              border: Border.all(
                color: _isRageMode ? Colors.red : Colors.purple.shade300,
                width: 3,
              ),
            ),
            child: Icon(
              Icons.shield,
              size: 100,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildUI() {
    final hpPercentage = widget.currentHp / widget.maxHp;
    
    return Column(
      children: [
        const SizedBox(height: 30),
        // ボス名とHP
        _buildBossInfo(hpPercentage),
        
        const Spacer(),
        
        // コンボカウンター
        if (_comboCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange, Colors.yellow],
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              '${_comboCount}x COMBO',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ).animate()
            .scale(duration: 200.ms)
            .shake(hz: 10, duration: 200.ms),
        
        const SizedBox(height: 20),
        
        // 攻撃ボタン
        _buildActionButtons(),
        
        const SizedBox(height: 50),
      ],
    );
  }
  
  Widget _buildBossInfo(double hpPercentage) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.purple.shade300,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isRageMode)
                Icon(Icons.warning, color: Colors.red, size: 24)
                  .animate(onPlay: (controller) => controller.repeat())
                  .shake(duration: 500.ms),
              const SizedBox(width: 8),
              Text(
                widget.bossName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'PHASE $_currentPhase',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // HPバー
          Stack(
            children: [
              Container(
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade700),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                height: 30,
                width: MediaQuery.of(context).size.width * hpPercentage * 0.85,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: LinearGradient(
                    colors: hpPercentage > 0.5
                        ? [Colors.green, Colors.lightGreen]
                        : hpPercentage > 0.2
                            ? [Colors.orange, Colors.yellow]
                            : [Colors.red, Colors.orange],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: Center(
                  child: Text(
                    '${widget.currentHp} / ${widget.maxHp}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // 通常攻撃
        GestureDetector(
          onTap: _performNormalAttack,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Colors.blue, Colors.cyan],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(
              Icons.touch_app,
              size: 50,
              color: Colors.white,
            ),
          ),
        ).animate()
          .scale(duration: 100.ms, curve: Curves.easeInOut),
        
        // 必殺技
        GestureDetector(
          onTap: _ultimateCharge >= 100 ? _performUltimateAttack : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: _ultimateCharge >= 100
                        ? [Colors.orange, Colors.red]
                        : [Colors.grey.shade700, Colors.grey.shade800],
                  ),
                  boxShadow: [
                    if (_ultimateCharge >= 100)
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.7),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                  ],
                ),
                child: Icon(
                  Icons.flash_on,
                  size: 60,
                  color: _ultimateCharge >= 100 ? Colors.white : Colors.grey.shade600,
                ),
              ),
              // チャージゲージ
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: _ultimateCharge / 100,
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation(
                    _ultimateCharge >= 100 ? Colors.yellow : Colors.orange,
                  ),
                  backgroundColor: Colors.grey.shade800,
                ),
              ),
            ],
          ),
        ).animate(
          effects: _ultimateCharge >= 100
              ? [
                  ShimmerEffect(duration: 1.seconds, color: Colors.yellow),
                  ScaleEffect(duration: 1.seconds, curve: Curves.easeInOut),
                ]
              : [],
        ),
      ],
    );
  }
  
  Widget _buildParticle(ParticleEffect particle) {
    return Positioned(
      left: particle.position.dx,
      top: particle.position.dy,
      child: Container(
        width: particle.size,
        height: particle.size,
        decoration: BoxDecoration(
          color: particle.color.withOpacity(1 - particle.lifetime / 60),
          shape: particle.type == ParticleType.confetti
              ? BoxShape.rectangle
              : BoxShape.circle,
        ),
      ),
    );
  }
  
  Widget _buildFloatingDamage(FloatingDamage damage) {
    return Positioned(
      left: damage.position.dx,
      top: damage.position.dy,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: damage.isUltimate
            ? BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange, Colors.red],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.7),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              )
            : null,
        child: DefaultTextStyle(
          style: TextStyle(
            fontSize: damage.isCritical ? 36 : 28,
            fontWeight: FontWeight.bold,
            color: damage.isCritical ? Colors.yellow : Colors.white,
          ),
          child: Text(
            damage.damage.toString(),
          ),
        ),
      ).animate()
        .moveY(
          begin: 0,
          end: -100,
          duration: 2.seconds,
          curve: Curves.easeOut,
        )
        .fadeOut(
          begin: 1,
          delay: 1.seconds,
          duration: 1.seconds,
        ),
    );
  }
  
  Widget _buildSlashEffect(SlashEffect slash) {
    return Positioned(
      left: slash.position.dx - 50,
      top: slash.position.dy - 50,
      child: Transform.rotate(
        angle: slash.angle,
        child: Container(
          width: 100,
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.transparent,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withOpacity(0.5),
                blurRadius: 10,
                spreadRadius: 5,
              ),
            ],
          ),
        ),
      ).animate()
        .scaleX(begin: 0, end: 1, duration: 200.ms)
        .fadeOut(delay: 200.ms, duration: 300.ms),
    );
  }
  
  Widget _buildVictoryOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'VICTORY!',
              style: TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.bold,
                color: Colors.yellow,
                shadows: [
                  Shadow(
                    color: Colors.orange,
                    blurRadius: 20,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
            ).animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut)
              .shimmer(duration: 1.seconds, color: Colors.white),
            const SizedBox(height: 20),
            const Text(
              'レイドボス撃破！',
              style: TextStyle(
                fontSize: 24,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    ).animate()
      .fadeIn(duration: 500.ms);
  }
  
  @override
  void dispose() {
    _bossIdleController.dispose();
    _damageFlashController.dispose();
    _comboController.dispose();
    _ultimateController.dispose();
    _victoryController.dispose();
    _shakeController.dispose();
    _comboTimer?.cancel();
    _particleTimer?.cancel();
    super.dispose();
  }
}

// サポートクラス
class FloatingDamage {
  final int damage;
  Offset position;
  final bool isCritical;
  final bool isUltimate;
  final int comboCount;
  int lifetime = 0;
  
  FloatingDamage({
    required this.damage,
    required this.position,
    this.isCritical = false,
    this.isUltimate = false,
    this.comboCount = 0,
  });
  
  void update() {
    position = Offset(position.dx, position.dy - 1);
    lifetime++;
  }
}

class ParticleEffect {
  Offset position;
  Offset velocity;
  final Color color;
  final double size;
  final ParticleType type;
  int lifetime = 0;
  
  ParticleEffect({
    required this.position,
    required this.velocity,
    required this.color,
    required this.size,
    required this.type,
  });
  
  void update() {
    position = Offset(
      position.dx + velocity.dx,
      position.dy + velocity.dy,
    );
    velocity = Offset(
      velocity.dx * 0.98,
      velocity.dy + 0.2,
    );
    lifetime++;
  }
}

class SlashEffect {
  final Offset position;
  final double angle;
  int lifetime = 0;
  
  SlashEffect({
    required this.position,
    required this.angle,
  });
  
  void update() {
    lifetime++;
  }
}

class PlayerAttack {
  final String playerName;
  final int damage;
  final DateTime timestamp;
  
  PlayerAttack({
    required this.playerName,
    required this.damage,
    required this.timestamp,
  });
}

enum ParticleType {
  fire,
  explosion,
  confetti,
  energy,
}

// バトルグラウンドペインター
class BattlegroundPainter extends CustomPainter {
  final int phase;
  final bool isRage;
  
  BattlegroundPainter({
    required this.phase,
    required this.isRage,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = (isRage ? Colors.red : Colors.purple).withOpacity(0.3);
    
    // グリッドライン
    for (int i = 0; i < 10; i++) {
      final y = size.height * (i / 10);
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
    
    for (int i = 0; i < 10; i++) {
      final x = size.width * (i / 10);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}