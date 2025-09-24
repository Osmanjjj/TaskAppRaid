import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;
import 'package:lottie/lottie.dart';
import 'dart:math' as math;
import 'dart:async';

// モンスターの状態
enum MonsterState {
  idle,
  attack,
  damage,
  defeat,
  specialAttack,
  rage,
  charging,
}

// モンスターアニメーションウィジェット
class MonsterAnimationWidget extends StatefulWidget {
  final String monsterType;
  final MonsterState state;
  final int level;
  final double scale;
  final VoidCallback? onAnimationComplete;
  final bool useRive;
  
  const MonsterAnimationWidget({
    Key? key,
    required this.monsterType,
    required this.state,
    this.level = 1,
    this.scale = 1.0,
    this.onAnimationComplete,
    this.useRive = false,
  }) : super(key: key);

  @override
  State<MonsterAnimationWidget> createState() => _MonsterAnimationWidgetState();
}

class _MonsterAnimationWidgetState extends State<MonsterAnimationWidget>
    with TickerProviderStateMixin {
  // アニメーションコントローラー
  late AnimationController _breathingController;
  late AnimationController _floatingController;
  late AnimationController _damageController;
  late AnimationController _glowController;
  
  // Riveコントローラー
  rive.StateMachineController? _riveController;
  rive.SMIInput<bool>? _attackTrigger;
  rive.SMIInput<bool>? _damageTrigger;
  rive.SMIInput<double>? _rageLevel;
  
  // エフェクト管理
  List<HitEffect> _hitEffects = [];
  List<AuraParticle> _auraParticles = [];
  Timer? _particleTimer;
  
  // ステート管理
  MonsterState _currentState = MonsterState.idle;
  bool _isTransitioning = false;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAuraEffect();
    _currentState = widget.state;
  }
  
  void _initializeAnimations() {
    // 呼吸アニメーション
    _breathingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);
    
    // 浮遊アニメーション
    _floatingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);
    
    // ダメージフラッシュ
    _damageController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    // 光るエフェクト
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
  }
  
  void _startAuraEffect() {
    _particleTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) return;
      
      setState(() {
        // オーラパーティクル生成
        if (_currentState == MonsterState.rage || _currentState == MonsterState.charging) {
          _auraParticles.add(AuraParticle(
            position: _getRandomPositionAroundMonster(),
            color: _getAuraColor(),
            size: math.Random().nextDouble() * 4 + 2,
          ));
        }
        
        // 古いパーティクルを削除
        _auraParticles.removeWhere((p) => p.lifetime > 60);
        _hitEffects.removeWhere((h) => h.lifetime > 30);
        
        // パーティクル更新
        for (var particle in _auraParticles) {
          particle.update();
        }
        for (var effect in _hitEffects) {
          effect.update();
        }
      });
    });
  }
  
  Offset _getRandomPositionAroundMonster() {
    final angle = math.Random().nextDouble() * math.pi * 2;
    final radius = 100 + math.Random().nextDouble() * 50;
    return Offset(
      150 + math.cos(angle) * radius,
      150 + math.sin(angle) * radius,
    );
  }
  
  Color _getAuraColor() {
    switch (_currentState) {
      case MonsterState.rage:
        return Colors.red.withOpacity(0.6);
      case MonsterState.charging:
        return Colors.purple.withOpacity(0.6);
      case MonsterState.specialAttack:
        return Colors.orange.withOpacity(0.6);
      default:
        return Colors.blue.withOpacity(0.3);
    }
  }
  
  @override
  void didUpdateWidget(MonsterAnimationWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _transitionToState(widget.state);
    }
  }
  
  void _transitionToState(MonsterState newState) {
    if (_isTransitioning) return;
    
    setState(() {
      _isTransitioning = true;
      _currentState = newState;
    });
    
    // ステート別の処理
    switch (newState) {
      case MonsterState.attack:
        _performAttackAnimation();
        break;
      case MonsterState.damage:
        _performDamageAnimation();
        break;
      case MonsterState.defeat:
        _performDefeatAnimation();
        break;
      case MonsterState.specialAttack:
        _performSpecialAttackAnimation();
        break;
      case MonsterState.rage:
        _enterRageMode();
        break;
      case MonsterState.charging:
        _startChargingAnimation();
        break;
      case MonsterState.idle:
      default:
        _returnToIdle();
    }
    
    // トランジション終了
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _isTransitioning = false;
        });
        widget.onAnimationComplete?.call();
      }
    });
  }
  
  void _performAttackAnimation() {
    _attackTrigger?.value = true;
    
    // 攻撃エフェクト
    setState(() {
      _hitEffects.add(HitEffect(
        position: const Offset(150, 150),
        type: HitEffectType.slash,
      ));
    });
  }
  
  void _performDamageAnimation() {
    _damageController.forward(from: 0);
    _damageTrigger?.value = true;
    
    // ダメージエフェクト
    setState(() {
      _hitEffects.add(HitEffect(
        position: const Offset(150, 150),
        type: HitEffectType.impact,
      ));
    });
  }
  
  void _performDefeatAnimation() {
    // 撃破演出
    for (int i = 0; i < 20; i++) {
      _auraParticles.add(AuraParticle(
        position: const Offset(150, 150),
        color: Colors.white,
        size: math.Random().nextDouble() * 6 + 4,
        velocity: Offset(
          (math.Random().nextDouble() - 0.5) * 10,
          -math.Random().nextDouble() * 10,
        ),
      ));
    }
  }
  
  void _performSpecialAttackAnimation() {
    // 特殊攻撃の予兆
    _glowController.repeat(reverse: true);
    
    // チャージエフェクト
    for (int i = 0; i < 10; i++) {
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (!mounted) return;
        setState(() {
          _auraParticles.add(AuraParticle(
            position: _getRandomPositionAroundMonster(),
            color: Colors.yellow,
            size: 5,
            isConverging: true,
          ));
        });
      });
    }
  }
  
  void _enterRageMode() {
    _rageLevel?.value = 1.0;
  }
  
  void _startChargingAnimation() {
    // チャージング演出
  }
  
  void _returnToIdle() {
    _attackTrigger?.value = false;
    _damageTrigger?.value = false;
    _rageLevel?.value = 0.0;
  }
  
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // オーラエフェクト
        ..._auraParticles.map((particle) => _buildAuraParticle(particle)),
        
        // モンスター本体
        AnimatedBuilder(
          animation: Listenable.merge([
            _breathingController,
            _floatingController,
            _damageController,
            _glowController,
          ]),
          builder: (context, child) {
            final breathing = 1 + _breathingController.value * 0.05;
            final floating = math.sin(_floatingController.value * math.pi * 2) * 10;
            final damageFlash = _damageController.value;
            final glow = _glowController.value;
            
            return Transform(
              transform: Matrix4.identity()
                ..translate(0.0, floating)
                ..scale(breathing * widget.scale),
              alignment: Alignment.center,
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.white.withOpacity(damageFlash * 0.5),
                  BlendMode.overlay,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // グローエフェクト
                    if (_currentState == MonsterState.rage || 
                        _currentState == MonsterState.specialAttack)
                      Container(
                        width: 300,
                        height: 300,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _getAuraColor().withOpacity(glow),
                              blurRadius: 50,
                              spreadRadius: 20,
                            ),
                          ],
                        ),
                      ),
                    
                    // モンスタービジュアル
                    widget.useRive ? _buildRiveMonster() : _buildLottieMonster(),
                  ],
                ),
              ),
            );
          },
        ),
        
        // ヒットエフェクト
        ..._hitEffects.map((effect) => _buildHitEffect(effect)),
        
        // ステータス表示
        if (widget.level > 1)
          Positioned(
            bottom: -20,
            child: _buildLevelBadge(),
          ),
      ],
    );
  }
  
  Widget _buildRiveMonster() {
    return SizedBox(
      width: 300,
      height: 300,
      child: rive.RiveAnimation.asset(
        'assets/rive/monsters/${widget.monsterType}.riv',
        onInit: (artboard) {
          _riveController = rive.StateMachineController.fromArtboard(
            artboard,
            'State Machine',
          );
          if (_riveController != null) {
            artboard.addController(_riveController!);
            _attackTrigger = _riveController!.findInput('attack');
            _damageTrigger = _riveController!.findInput('damage');
            _rageLevel = _riveController!.findInput('rage');
          }
        },
      ),
    );
  }
  
  Widget _buildLottieMonster() {
    String animationFile;
    switch (_currentState) {
      case MonsterState.attack:
        animationFile = 'attack';
        break;
      case MonsterState.damage:
        animationFile = 'damage';
        break;
      case MonsterState.defeat:
        animationFile = 'defeat';
        break;
      default:
        animationFile = 'idle';
    }
    
    return SizedBox(
      width: 300,
      height: 300,
      child: Lottie.asset(
        'assets/lottie/monsters/${widget.monsterType}_$animationFile.json',
        repeat: _currentState == MonsterState.idle,
        onLoaded: (composition) {
          // アニメーション読み込み完了
        },
      ),
    );
  }
  
  Widget _buildAuraParticle(AuraParticle particle) {
    return Positioned(
      left: particle.position.dx,
      top: particle.position.dy,
      child: AnimatedContainer(
        duration: particle.isConverging 
            ? const Duration(milliseconds: 500)
            : const Duration(milliseconds: 100),
        width: particle.size,
        height: particle.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: particle.color.withOpacity(1 - particle.lifetime / 60),
          boxShadow: [
            BoxShadow(
              color: particle.color.withOpacity(0.5),
              blurRadius: particle.size * 2,
              spreadRadius: particle.size,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHitEffect(HitEffect effect) {
    Widget effectWidget;
    
    switch (effect.type) {
      case HitEffectType.slash:
        effectWidget = CustomPaint(
          size: const Size(100, 100),
          painter: SlashPainter(
            progress: 1 - effect.lifetime / 30,
            color: Colors.white,
          ),
        );
        break;
      case HitEffectType.impact:
        effectWidget = Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withOpacity(1 - effect.lifetime / 30),
              width: 3,
            ),
          ),
        );
        break;
      case HitEffectType.explosion:
        effectWidget = Lottie.asset(
          'assets/lottie/effects/explosion.json',
          width: 150,
          height: 150,
        );
        break;
    }
    
    return Positioned(
      left: effect.position.dx - 50,
      top: effect.position.dy - 50,
      child: effectWidget,
    );
  }
  
  Widget _buildLevelBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade700, Colors.purple.shade500],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purple.shade300, width: 2),
      ),
      child: Text(
        'Lv.${widget.level}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _breathingController.dispose();
    _floatingController.dispose();
    _damageController.dispose();
    _glowController.dispose();
    _particleTimer?.cancel();
    super.dispose();
  }
}

// オーラパーティクル
class AuraParticle {
  Offset position;
  final Color color;
  double size;
  int lifetime = 0;
  Offset velocity;
  final bool isConverging;
  
  AuraParticle({
    required this.position,
    required this.color,
    required this.size,
    this.velocity = const Offset(0, -1),
    this.isConverging = false,
  });
  
  void update() {
    if (isConverging) {
      // 中心に収束
      position = Offset(
        position.dx * 0.95 + 150 * 0.05,
        position.dy * 0.95 + 150 * 0.05,
      );
    } else {
      position = Offset(
        position.dx + velocity.dx,
        position.dy + velocity.dy,
      );
    }
    lifetime++;
  }
}

// ヒットエフェクト
class HitEffect {
  final Offset position;
  final HitEffectType type;
  int lifetime = 0;
  
  HitEffect({
    required this.position,
    required this.type,
  });
  
  void update() {
    lifetime++;
  }
}

enum HitEffectType {
  slash,
  impact,
  explosion,
}

// スラッシュペインター
class SlashPainter extends CustomPainter {
  final double progress;
  final Color color;
  
  SlashPainter({
    required this.progress,
    required this.color,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(1 - progress)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    final path = Path();
    final startPoint = Offset(size.width * 0.2, size.height * 0.8);
    final endPoint = Offset(size.width * 0.8, size.height * 0.2);
    
    path.moveTo(startPoint.dx, startPoint.dy);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.5,
      endPoint.dx * progress,
      endPoint.dy * progress,
    );
    
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}