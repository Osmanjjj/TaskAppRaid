import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import '../models/raid.dart';
import '../theme/game_theme.dart';
import '../services/sound_manager.dart';

class RaidBattleScreen extends StatefulWidget {
  final RaidBattle raid;
  
  const RaidBattleScreen({
    super.key,
    required this.raid,
  });

  @override
  State<RaidBattleScreen> createState() => _RaidBattleScreenState();
}

class _RaidBattleScreenState extends State<RaidBattleScreen>
    with TickerProviderStateMixin {
  final SoundManager _soundManager = SoundManager();
  late AnimationController _attackAnimationController;
  late AnimationController _damageAnimationController;
  late AnimationController _bossAnimationController;
  late Animation<double> _attackAnimation;
  late Animation<double> _damageNumberAnimation;
  late Animation<double> _bossShakeAnimation;
  
  int _currentHp = 0;
  int _totalDamageDealt = 0;
  int _comboCount = 0;
  bool _isAttacking = false;
  List<_DamageNumber> _damageNumbers = [];
  Timer? _autoAttackTimer;
  
  // バトルポイント関連
  int _availableBattlePoints = 100; // TODO: 実際のポイントを取得
  int _attackCost = 10;
  
  @override
  void initState() {
    super.initState();
    _currentHp = widget.raid.currentHp;
    
    // アニメーションの初期化
    _attackAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _damageAnimationController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );
    
    _bossAnimationController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    
    _attackAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(
      parent: _attackAnimationController,
      curve: Curves.elasticOut,
    ));
    
    _damageNumberAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _damageAnimationController,
      curve: Curves.easeOut,
    ));
    
    _bossShakeAnimation = Tween<double>(
      begin: 0.0,
      end: 10.0,
    ).animate(CurvedAnimation(
      parent: _bossAnimationController,
      curve: Curves.elasticIn,
    ));
    
    // 他のプレイヤーの攻撃をシミュレート
    _startOtherPlayersSimulation();
  }
  
  @override
  void dispose() {
    _attackAnimationController.dispose();
    _damageAnimationController.dispose();
    _bossAnimationController.dispose();
    _autoAttackTimer?.cancel();
    super.dispose();
  }
  
  void _startOtherPlayersSimulation() {
    // 2秒ごとに他のプレイヤーの攻撃をシミュレート
    _autoAttackTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_currentHp > 0 && mounted) {
        final otherPlayerDamage = 500 + math.Random().nextInt(1500);
        setState(() {
          _currentHp = math.max(0, _currentHp - otherPlayerDamage);
          _addDamageNumber(otherPlayerDamage, isOtherPlayer: true);
        });
      }
    });
  }
  
  void _performAttack() async {
    if (_isAttacking || _availableBattlePoints < _attackCost) return;
    if (_currentHp <= 0) return;
    
    setState(() {
      _isAttacking = true;
      _availableBattlePoints -= _attackCost;
      _comboCount++;
    });
    
    // 攻撃サウンド再生
    _soundManager.playSE('attack');
    _soundManager.playHaptic(HapticType.heavy);
    
    // 攻撃アニメーション
    _attackAnimationController.forward();
    _bossAnimationController.forward();
    
    // ダメージ計算（コンボボーナス付き）
    final baseDamage = 1000 + math.Random().nextInt(500);
    final comboDamage = baseDamage * (1 + (_comboCount * 0.1));
    final finalDamage = comboDamage.round();
    
    setState(() {
      _currentHp = math.max(0, _currentHp - finalDamage);
      _totalDamageDealt += finalDamage;
      _addDamageNumber(finalDamage);
    });
    
    // アニメーションリセット
    await Future.delayed(const Duration(milliseconds: 300));
    _attackAnimationController.reverse();
    _bossAnimationController.reverse();
    
    setState(() {
      _isAttacking = false;
    });
    
    // ボス撃破チェック
    if (_currentHp <= 0) {
      _soundManager.playSE('victory');
      _soundManager.playHaptic(HapticType.success);
      _onBossDefeated();
    }
    
    // コンボリセット
    if (_comboCount > 0) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && DateTime.now().difference(_lastAttackTime).inSeconds > 2) {
          setState(() {
            _comboCount = 0;
          });
        }
      });
    }
    
    _lastAttackTime = DateTime.now();
  }
  
  DateTime _lastAttackTime = DateTime.now();
  
  void _addDamageNumber(int damage, {bool isOtherPlayer = false}) {
    final damageNumber = _DamageNumber(
      damage: damage,
      position: Offset(
        150 + math.Random().nextDouble() * 100,
        200 + math.Random().nextDouble() * 50,
      ),
      isOtherPlayer: isOtherPlayer,
    );
    
    setState(() {
      _damageNumbers.add(damageNumber);
    });
    
    // 1秒後に削除
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _damageNumbers.remove(damageNumber);
        });
      }
    });
  }
  
  void _onBossDefeated() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: GameTheme.darkBackground,
        title: const Text(
          '🎉 討伐成功！',
          style: TextStyle(color: Colors.white, fontSize: 24),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events,
              size: 80,
              color: GameTheme.primaryGold,
            ),
            const SizedBox(height: 16),
            Text(
              '${widget.raid.bossName}を討伐しました！',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _buildResultRow('与えたダメージ', '$_totalDamageDealt'),
                  _buildResultRow('最大コンボ', '$_comboCount'),
                  _buildResultRow('獲得報酬', '結晶 x10'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              '完了',
              style: TextStyle(color: GameTheme.primaryGold),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildResultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          Text(
            value,
            style: TextStyle(
              color: GameTheme.primaryGold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    final hpPercentage = _currentHp / widget.raid.totalHp;
    
    return Scaffold(
      backgroundColor: GameTheme.darkBackground,
      appBar: AppBar(
        title: Text('${widget.raid.bossName} 討伐戦'),
        backgroundColor: Colors.red.shade900,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  Icon(Icons.flash_on, color: GameTheme.primaryGold, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '$_availableBattlePoints',
                    style: TextStyle(
                      color: GameTheme.primaryGold,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 背景グラデーション
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.red.shade900.withOpacity(0.3),
                  Colors.black,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          
          Column(
            children: [
              // ボスエリア
              Expanded(
                flex: 2,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // ボスアニメーション
                    AnimatedBuilder(
                      animation: _bossAnimationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(_bossShakeAnimation.value * (math.Random().nextBool() ? 1 : -1), 0),
                          child: Transform.scale(
                            scale: _isAttacking ? 1.2 : 1.0,
                            child: Container(
                              width: 250,
                              height: 250,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    _currentHp <= 0 
                                        ? Colors.grey.withOpacity(0.5)
                                        : Colors.red.withOpacity(0.8),
                                    Colors.transparent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _currentHp <= 0 
                                        ? Colors.grey.withOpacity(0.3)
                                        : Colors.red.withOpacity(0.5),
                                    blurRadius: 30,
                                    spreadRadius: 10,
                                  ),
                                ],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // ボス本体（ドラゴン）
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      // ドラゴンの体
                                      Transform.rotate(
                                        angle: -0.2,
                                        child: Icon(
                                          Icons.pets,  // ドラゴンの胴体として使用
                                          size: 100,
                                          color: _currentHp <= 0 ? Colors.grey : Colors.red[800],
                                        ),
                                      ),
                                      // ドラゴンの翼
                                      Transform.scale(
                                        scaleX: 1.5,
                                        child: Icon(
                                          Icons.expand_less,  // 翼として使用
                                          size: 140,
                                          color: _currentHp <= 0 ? Colors.grey[700] : Colors.red[900],
                                        ),
                                      ),
                                      // ドラゴンの頭
                                      Positioned(
                                        top: 50,
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: _currentHp <= 0 ? Colors.grey[600] : Colors.red[700],
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.3),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: _currentHp <= 0 ? Colors.grey[400] : Colors.yellow,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: _currentHp <= 0 ? Colors.grey[400] : Colors.yellow,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // レベル表示
                                  Positioned(
                                    top: 20,
                                    right: 20,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Lv.50',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    // ダメージ数値
                    ..._damageNumbers.map((damageNumber) {
                      return Positioned(
                        left: damageNumber.position.dx,
                        top: damageNumber.position.dy,
                        child: _DamageNumberWidget(
                          damage: damageNumber.damage,
                          isOtherPlayer: damageNumber.isOtherPlayer,
                        ),
                      );
                    }),
                    
                    // HP表示
                    Positioned(
                      top: 40,
                      left: 20,
                      right: 20,
                      child: Column(
                        children: [
                          Text(
                            widget.raid.bossName ?? 'Unknown Boss',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: GameTheme.primaryGold.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'HP',
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                    Text(
                                      '$_currentHp / ${widget.raid.totalHp}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: hpPercentage,
                                    minHeight: 20,
                                    backgroundColor: Colors.black.withOpacity(0.5),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      hpPercentage > 0.5
                                          ? Colors.green
                                          : hpPercentage > 0.2
                                              ? Colors.orange
                                              : Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // プレイヤーエリア
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  border: Border(
                    top: BorderSide(
                      color: GameTheme.primaryGold.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    // ステータス
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatCard('ダメージ', _totalDamageDealt.toString()),
                        _buildStatCard('コンボ', 'x$_comboCount'),
                        _buildStatCard('参加者', '${widget.raid.participantCount}'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    // 攻撃ボタン
                    AnimatedBuilder(
                      animation: _attackAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _attackAnimation.value,
                          child: GestureDetector(
                            onTap: _performAttack,
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: _availableBattlePoints >= _attackCost
                                      ? [
                                          Colors.red,
                                          Colors.red.shade700,
                                        ]
                                      : [
                                          Colors.grey.shade600,
                                          Colors.grey.shade800,
                                        ],
                                ),
                                boxShadow: [
                                  if (_isAttacking)
                                    BoxShadow(
                                      color: Colors.red,
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.flash_on,
                                    size: 40,
                                    color: Colors.white,
                                  ),
                                  const Text(
                                    'ATTACK',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '-$_attackCost BP',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: GameTheme.primaryGold.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: GameTheme.primaryGold,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _DamageNumber {
  final int damage;
  final Offset position;
  final bool isOtherPlayer;
  
  _DamageNumber({
    required this.damage,
    required this.position,
    this.isOtherPlayer = false,
  });
}

class _DamageNumberWidget extends StatefulWidget {
  final int damage;
  final bool isOtherPlayer;
  
  const _DamageNumberWidget({
    Key? key,
    required this.damage,
    this.isOtherPlayer = false,
  }) : super(key: key);
  
  @override
  State<_DamageNumberWidget> createState() => _DamageNumberWidgetState();
}

class _DamageNumberWidgetState extends State<_DamageNumberWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _scaleAnimation;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    ));
    
    _slideAnimation = Tween<double>(
      begin: 0.0,
      end: -80.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));
    
    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.3, curve: Curves.elasticOut),
    ));
    
    _controller.forward();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: widget.isOtherPlayer 
                        ? [Colors.white24, Colors.white12]
                        : [GameTheme.primaryGold, GameTheme.primaryGold.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: widget.isOtherPlayer ? Colors.white24 : GameTheme.primaryGold.withOpacity(0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Text(
                  '${widget.damage}',
                  style: TextStyle(
                    color: widget.isOtherPlayer ? Colors.white : Colors.black87,
                    fontSize: widget.isOtherPlayer ? 18 : 24,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}