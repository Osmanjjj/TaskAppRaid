import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;
import '../models/raid.dart';
import '../theme/game_theme.dart';
import '../services/sound_manager.dart';
import '../services/raid_boss_attack_service.dart';
import '../services/player_defense_service.dart';
import '../services/monster_attack_service.dart';
import '../services/defeat_penalty_service.dart';
import '../widgets/boss_attack_warning_widget.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/player_status_widget.dart';
import '../widgets/battle_damage_effect.dart';
import '../widgets/dragon_boss_widget.dart';
import '../widgets/boss_attack_effect.dart';
import '../models/character_skill.dart';
import '../services/bp_service.dart';
import '../services/skill_cooldown_service.dart';
import '../widgets/skill_animation_widget.dart';
import '../services/mvp_gacha_service.dart';
import '../widgets/guard_effect_widget.dart';
import '../widgets/guard_border_effect.dart';

// Helper classes
class _DamageNumber {
  final int damage;
  final Offset position;
  final bool isOtherPlayer;
  final DateTime timestamp;
  
  _DamageNumber({
    required this.damage,
    required this.position,
    this.isOtherPlayer = false,
  }) : timestamp = DateTime.now();
}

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
  RaidBossAttackService? _bossAttackService;
  PlayerDefenseService? _defenseService;
  MonsterAttackService? _monsterService;
  DefeatPenaltyService? _defeatPenaltyService;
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
  Timer? _bossAttackTimer;
  bool _showBossAttackEffect = false;
  String _currentBossAttack = '';
  
  // プレイヤーHP関連
  int _playerMaxHp = 1000;
  int _playerCurrentHp = 1000;
  
  // バトルポイント関連
  int _currentBP = 0;
  final BPService _bpService = BPService();
  final SkillCooldownService _cooldownService = SkillCooldownService();
  
  // キャラクターとスキル関連
  String _selectedCharacterId = 'char_001'; // デフォルトキャラクター
  List<CharacterSkill> _availableSkills = [];
  Map<String, Duration?> _skillCooldowns = {};
  
  // ガードエフェクト関連
  bool _showGuardEffect = false;
  bool _showGuardBlockEffect = false;
  
  @override
  void initState() {
    super.initState();
    _currentHp = widget.raid.currentHp;
    
    // サービス初期化 - シングルトンパターンを削除済み
    _bossAttackService = RaidBossAttackService();
    _defenseService = PlayerDefenseService();
    _monsterService = MonsterAttackService();
    _defeatPenaltyService = DefeatPenaltyService();
    
    // 敗北ペナルティサービスの初期化
    _initializeDefeatPenalty();
    
    // 非同期初期化とデバッグ攻撃
    _initializeServices();
    
    // BP とスキルの初期化
    _loadBPAndSkills();
    
    // ボスの攻撃タイマー開始
    _startBossAttacks();
    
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
    _bossAttackTimer?.cancel();
    _bossAttackService?.removeListener(_handleBossAttack);
    _bossAttackService?.dispose();
    _defenseService?.dispose();
    _monsterService?.dispose();
    _defeatPenaltyService?.dispose();
    _bossAttackService = null;
    _defenseService = null;
    _monsterService = null;
    _defeatPenaltyService = null;
    super.dispose();
  }
  
  // 敗北ペナルティサービスの初期化
  Future<void> _initializeDefeatPenalty() async {
    if (_defeatPenaltyService != null) {
      await _defeatPenaltyService!.initialize();
      
      // クールダウン中かチェック
      if (!_defeatPenaltyService!.canBattle) {
        // クールダウン中なので復活オプションを表示
        _showRevivalOptions();
      }
    }
  }
  
  // 復活オプションダイアログを表示
  Future<void> _showRevivalOptions() async {
    final option = await _defeatPenaltyService!.checkRevivalOptions();
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          backgroundColor: GameTheme.darkBackground,
          title: const Text(
            '⏰ クールダウン中',
            style: TextStyle(color: Colors.orange, fontSize: 24),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.timer_off,
                size: 80,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              Text(
                '残り時間: ${_defeatPenaltyService!.remainingCooldown.inMinutes}分${_defeatPenaltyService!.remainingCooldown.inSeconds % 60}秒',
                style: const TextStyle(color: Colors.white, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (option != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: GameTheme.primaryGold),
                  ),
                  child: Column(
                    children: [
                      Text(
                        option.description,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      if (option.requirement != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          option.requirement!,
                          style: TextStyle(color: GameTheme.primaryGold, fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (option.type == RevivalType.freeToken && _defeatPenaltyService!.reviveTokens > 0)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final success = await _defeatPenaltyService!.performRevival(RevivalType.freeToken);
                      if (success && mounted) {
                        Navigator.of(context).pop();
                        // バトルを再開
                        setState(() {
                          _playerCurrentHp = _playerMaxHp;
                        });
                      }
                    },
                    icon: const Icon(Icons.favorite),
                    label: Text('無料復活 (残り${_defeatPenaltyService!.reviveTokens}回)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop(); // バトル画面も閉じる
              },
              child: Text(
                '戻る',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _loadBPAndSkills() async {
    // BP初期化
    await _bpService.initializeBP();
    _currentBP = await _bpService.getCurrentBP();
    
    // メインキャラクターのスキル取得
    _availableSkills = CharacterSkills.getSkillsForCharacter(_selectedCharacterId);
    
    // クールダウン状態の取得
    for (final skill in _availableSkills) {
      final cooldown = await _cooldownService.getCooldownRemaining(
        _selectedCharacterId,
        skill.id,
      );
      _skillCooldowns[skill.id] = cooldown;
    }
    
    if (mounted) {
      setState(() {});
    }
  }
  
  Future<void> _initializeServices() async {
    // 初期化
    if (_bossAttackService != null) {
      await _bossAttackService!.initialize();
      // ボス攻撃のリスナー設定
      _bossAttackService!.addListener(_handleBossAttack);
    }
    
    // PlayerDefenseServiceにはinitializeメソッドがないため削除
    // _defenseServiceはシングルトンで自己初期化済み
    
    if (_monsterService != null) {
      await _monsterService!.initialize();
      // モンスターサービスの攻撃タイマーを開始
      _monsterService!.startAttackCycle();
    }
    
    // デバッグ用：3秒後に攻撃を発動（画面表示待ち）
    await Future.delayed(const Duration(seconds: 3));
    if (mounted && _bossAttackService != null) {
      _bossAttackService!.debugTriggerAttack();
      print('デバッグ：ボス攻撃を発動しました');
    }
  }
  
  void _startBossAttacks() {
    // 3秒ごとにボスが攻撃
    _bossAttackTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_currentHp > 0 && mounted) {
        // ランダムな攻撃タイプを選択
        final attacks = ['fireball', 'slash', 'roar'];
        final randomAttack = attacks[math.Random().nextInt(attacks.length)];
        
        if (mounted) {
          setState(() {
            _currentBossAttack = randomAttack;
            _showBossAttackEffect = true;
          });
        }
        
        // 攻撃エフェクト後にダメージ処理
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) {
            final damage = 50 + math.Random().nextInt(150);
            // プレイヤーにダメージを与える
            if (mounted) {
              setState(() {
                _playerCurrentHp = math.max(0, _playerCurrentHp - damage);
                _addDamageNumber(damage, isOtherPlayer: false);
                
                // プレイヤーが倒された場合
                if (_playerCurrentHp <= 0) {
                  _onPlayerDefeated();
                }
              });
            }
          }
        });
      } else if (_currentHp <= 0) {
        timer.cancel();
      }
    });
  }
  
  void _handleBossAttack() async {
    if (_bossAttackService == null || _defenseService == null) return;
    
    if (_bossAttackService!.isCharging && _bossAttackService!.chargeTimeRemaining == 0) {
      // ボス攻撃実行時の処理
      final attack = _bossAttackService!.nextAttack;
      if (attack != null) {
        // 防御判定
        final defenseResult = await _defenseService!.executeDefenseAction(
          attack.baseDamage,
        );
        
        if (defenseResult.dodged) {
          // 回避成功時のエフェクト
          if (mounted) {
            setState(() {
              _showGuardEffect = true;
            });
            _soundManager.playSE('dodge'); // 回避音
            
            // 1秒後にエフェクトを非表示
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                setState(() {
                  _showGuardEffect = false;
                });
              }
            });
          }
        } else {
          // ダメージを受けた場合
          if (defenseResult.blocked) {
            // ガード成功時のエフェクト
            if (mounted) {
              setState(() {
                _showGuardBlockEffect = true;
              });
              _soundManager.playSE('guard'); // ガード音
              
              // 0.5秒後にエフェクトを非表示
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  setState(() {
                    _showGuardBlockEffect = false;
                  });
                }
              });
            }
          } else {
            // 通常ダメージ時の演出
            _bossAnimationController.forward().then((_) {
              _bossAnimationController.reverse();
            });
            _soundManager.playSE('damage'); // ダメージ音
          }
          
          // ダメージ表示
          if (mounted) {
            setState(() {
              _addDamageNumber(defenseResult.finalDamage, isOtherPlayer: false);
            });
          }
        }
        
        // カウンター攻撃
        if (defenseResult.countered && _defenseService != null) {
          final counterDamage = await _defenseService!.executeCounter();
          if (counterDamage > 0 && mounted) {
            setState(() {
              _currentHp = math.max(0, _currentHp - counterDamage);
              _totalDamageDealt += counterDamage;
              _addDamageNumber(counterDamage);
            });
          }
        }
      }
    }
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
  
  // スキル使用
  Future<void> _useSkill(CharacterSkill skill) async {
    if (_isAttacking) return;
    
    // BP確認
    if (_currentBP < skill.bpCost) {
      _soundManager.playSE('error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('BPが不足しています！（必要: ${skill.bpCost} BP）'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }
    
    // クールダウン確認
    final canUse = await _cooldownService.canUseSkill(_selectedCharacterId, skill.id);
    if (!canUse) {
      _soundManager.playSE('error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('スキルはクールダウン中です'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    
    setState(() => _isAttacking = true);
    
    // スキルアニメーション表示
    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (context) => SkillAnimationWidget(
        skill: skill,
        onAnimationComplete: () {
          Navigator.of(context).pop();
        },
      ),
    );
    
    // BP消費
    final bpConsumed = await _bpService.consumeBP(skill.bpCost);
    if (!bpConsumed) {
      setState(() => _isAttacking = false);
      return;
    }
    
    // ダメージ計算
    final baseDamage = 100;
    final damage = (baseDamage * skill.damageMultiplier).toInt();
    
    // 特殊効果処理
    if (skill.effect.contains('回復')) {
      // 回復スキル
      setState(() {
        _playerCurrentHp = (_playerCurrentHp + (_playerMaxHp * 0.3).toInt())
            .clamp(0, _playerMaxHp);
      });
      _soundManager.playSE('heal');
    } else if (skill.effect.contains('防御無視')) {
      // 防御無視攻撃
      _dealDamage((damage * 1.5).toInt());
    } else if (skill.effect.contains('連続攻撃')) {
      // 連続攻撃
      final hits = skill.effect.contains('5連続') ? 5 : 2;
      for (int i = 0; i < hits; i++) {
        await Future.delayed(const Duration(milliseconds: 200));
        _dealDamage(damage ~/ hits);
      }
    } else {
      // 通常ダメージ
      _dealDamage(damage);
    }
    
    // スキル使用記録
    await _cooldownService.recordSkillUsage(_selectedCharacterId, skill);
    
    // クールダウン更新
    if (skill.cooldown != null) {
      _skillCooldowns[skill.id] = skill.cooldown;
    }
    
    // BP更新
    _currentBP = await _bpService.getCurrentBP();
    
    setState(() => _isAttacking = false);
  }
  
  void _dealDamage(int damage) {
    setState(() {
      _currentHp = (_currentHp - damage).clamp(0, widget.raid.totalHp);
      _totalDamageDealt += damage;
      _comboCount++;
    });
    
    // ダメージ数値表示
    _damageNumbers.add(
      _DamageNumber(
        damage: damage,
        position: Offset(
          MediaQuery.of(context).size.width / 2 - 50 + 
          (DateTime.now().millisecondsSinceEpoch % 100 - 50),
          300,
        ),
        isOtherPlayer: false,
      ),
    );
    
    // アニメーション
    _attackAnimationController.forward().then((_) {
      _attackAnimationController.reverse();
    });
    _bossAnimationController.forward().then((_) {
      _bossAnimationController.reverse();
    });
    _damageAnimationController.forward();
    
    // サウンド
    _soundManager.playSE(damage > 200 ? 'special' : 'attack');
    _soundManager.playHaptic(HapticType.medium);
    
    // ボス撃破チェック
    if (_currentHp <= 0) {
      _onBossDefeated();
    }
    
    // ダメージ数値のクリーンアップ
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _damageNumbers.removeWhere((d) => 
            DateTime.now().difference(d.timestamp).inSeconds > 2
          );
        });
      }
    });
  }
  
  void _performAttack() async {
    // デバッグログ
    print('Attack button pressed - BP: $_currentBP, Cost: 10, isAttacking: $_isAttacking');
    
    if (_isAttacking) {
      print('Already attacking');
      return;
    }
    
    if (_currentBP < 10) {
      print('Not enough BP');
      // BP不足の通知
      _soundManager.playSE('error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('BP不足です！'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    
    if (_currentHp <= 0) {
      print('Boss already defeated');
      return;
    }
    
    setState(() {
      _isAttacking = true;
      // BP消費は_useSkillメソッドで行うのでここでは不要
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
  
  void _onPlayerDefeated() async {
    _bossAttackTimer?.cancel();
    _autoAttackTimer?.cancel();
    
    // 敗北を記録
    await _defeatPenaltyService?.recordDefeat();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: GameTheme.darkBackground,
        title: const Text(
          '💀 戦闘不能',
          style: TextStyle(color: Colors.red, fontSize: 24),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.sentiment_very_dissatisfied,
              size: 80,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            const Text(
              'HPが0になりました',
              style: TextStyle(color: Colors.white),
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
            child: const Text(
              '戻る',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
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
  
  @override
  Widget build(BuildContext context) {
    final hpPercentage = _currentHp / widget.raid.totalHp;
    
    return Consumer<PlayerDefenseService>(
      builder: (context, defenseService, _) {
        return GuardBorderEffect(
          isGuarding: defenseService.isDefending,
          isPerfectGuard: defenseService.isPerfectGuardActive,
          child: Scaffold(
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
                          '$_currentBP',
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
            body: MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: _bossAttackService),
                ChangeNotifierProvider.value(value: _defenseService),
                ChangeNotifierProvider.value(value: _monsterService),
              ],
              child: Stack(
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
            
            // 上部に攻撃警告の小さい表示
            Positioned(
              top: 50,
              left: 0,
              right: 0,
              child: Center(
                child: Consumer<RaidBossAttackService>(
                  builder: (context, bossService, _) {
                    if (bossService.isCharging && bossService.nextAttack != null) {
                      final attack = bossService.nextAttack!;
                      final timeRemaining = bossService.chargeTimeRemaining;
                      
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: attack.effectColor, width: 2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.warning, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              '${attack.name} - $timeRemaining秒',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
            
            // プレイヤーステータス表示（右下に小さく）
            Positioned(
              bottom: 120,
              right: 20,
              child: Container(
                width: 200,
                child: Consumer<MonsterAttackService>(
                  builder: (context, service, _) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: GameTheme.primaryGold.withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('HP', style: TextStyle(color: Colors.white70, fontSize: 12)),
                              Text('${service.playerHp}/${service.maxHp}', 
                                style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: service.hpPercentage,
                            backgroundColor: Colors.black.withOpacity(0.5),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              service.hpPercentage > 0.5 ? Colors.green : 
                              service.hpPercentage > 0.2 ? Colors.orange : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            
            // ダメージエフェクト
            Consumer<MonsterAttackService>(
              builder: (context, service, _) {
                if (service.lastDamage > 0) {
                  return Positioned(
                    left: MediaQuery.of(context).size.width / 2 - 50,
                    top: MediaQuery.of(context).size.height / 2 - 50,
                    child: BattleDamageEffect(
                      damage: service.lastDamage,
                      type: DamageType.normal,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            
            // ガードエフェクト（プレイヤー前面）
            if (_showGuardEffect)
              Positioned(
                left: MediaQuery.of(context).size.width / 2 - 100,
                bottom: 200,
                child: Consumer<PlayerDefenseService>(
                  builder: (context, defenseService, _) {
                    return GuardEffectWidget(
                      isActive: _showGuardEffect,
                      isPerfectGuard: defenseService.isPerfectGuardActive,
                      size: 200,
                    );
                  },
                ),
              ),
            
            // ガードブロックエフェクト
            if (_showGuardBlockEffect)
              Positioned(
                left: MediaQuery.of(context).size.width / 2 - 50,
                bottom: 250,
                child: GuardBlockEffect(
                  onComplete: () {
                    if (mounted) {
                      setState(() {
                        _showGuardBlockEffect = false;
                      });
                    }
                  },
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
                                  // 新しいドラゴンウィジェット
                                  DragonBossWidget(
                                    isDead: _currentHp <= 0,
                                    shakeOffset: _bossShakeAnimation.value,
                                    onHit: () {
                                      // ヒット時の処理
                                      _bossAnimationController.forward().then((_) {
                                        _bossAnimationController.reverse();
                                      });
                                    },
                                  ),
                                  // ボスの攻撃エフェクト
                                  if (_showBossAttackEffect)
                                    BossAttackEffect(
                                      attackType: _currentBossAttack,
                                      onAnimationComplete: () {
                                        if (mounted) {
                                          setState(() {
                                            _showBossAttackEffect = false;
                                          });
                                        }
                                      },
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
                    
                    // HP表示（位置を調整）
                    Positioned(
                      bottom: 20,  // topからbottomに変更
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
                    // プレイヤーHP表示
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.shade900.withOpacity(0.8),
                            Colors.green.shade800.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.green.shade400.withOpacity(0.5),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.person,
                                    color: Colors.green[300],
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'プレイヤーHP',
                                    style: TextStyle(
                                      color: Colors.green[200],
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '$_playerCurrentHp / $_playerMaxHp',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Stack(
                            children: [
                              Container(
                                height: 20,
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 500),
                                height: 20,
                                width: MediaQuery.of(context).size.width * 0.8 * 
                                       (_playerCurrentHp / _playerMaxHp),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: _playerCurrentHp / _playerMaxHp > 0.5
                                        ? [Colors.green[400]!, Colors.green[600]!]
                                        : _playerCurrentHp / _playerMaxHp > 0.2
                                            ? [Colors.orange[400]!, Colors.orange[600]!]
                                            : [Colors.red[400]!, Colors.red[600]!],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _playerCurrentHp / _playerMaxHp > 0.5
                                          ? Colors.green.withOpacity(0.5)
                                          : _playerCurrentHp / _playerMaxHp > 0.2
                                              ? Colors.orange.withOpacity(0.5)
                                              : Colors.red.withOpacity(0.5),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                              Positioned.fill(
                                child: Center(
                                  child: Text(
                                    '${(_playerCurrentHp / _playerMaxHp * 100).toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black,
                                          blurRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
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
                    
                    // BP表示
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: GameTheme.primaryGold.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.flash_on, color: Colors.yellow, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'BP: $_currentBP / ${BPService.MAX_BP}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // スキルボタン
                    Container(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _availableSkills.length,
                        itemBuilder: (context, index) {
                          final skill = _availableSkills[index];
                          final cooldown = _skillCooldowns[skill.id];
                          final canUse = _currentBP >= skill.bpCost && 
                                        (cooldown == null || cooldown.inSeconds <= 0);
                          
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: SkillButton(
                              skill: skill,
                              enabled: canUse,
                              currentBP: _currentBP,
                              cooldownRemaining: cooldown,
                              onTap: () => _useSkill(skill),
                            ),
                          );
                        },
                      ),
                    ),
                    // 防御ボタンを追加
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // 防御モードボタン
                        Consumer<PlayerDefenseService>(
                          builder: (context, defense, _) {
                            return GestureDetector(
                              onTap: () {
                                defense.toggleDefenseMode();
                                _soundManager.playSE('open');
                              },
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: defense.isDefending
                                      ? Colors.blue.withOpacity(0.8)
                                      : Colors.grey.withOpacity(0.6),
                                  border: Border.all(
                                    color: defense.isDefending
                                        ? Colors.lightBlue
                                        : Colors.grey,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.shield,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                    Text(
                                      defense.isDefending ? '防御中' : '防御',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        
                        // パーフェクトガードボタン
                        Consumer<PlayerDefenseService>(
                          builder: (context, defense, _) {
                            return GestureDetector(
                              onTap: defense.isPerfectGuardActive
                                  ? null
                                  : () {
                                      defense.activatePerfectGuard();
                                      _soundManager.playSE('special');
                                    },
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: defense.isPerfectGuardActive
                                      ? Colors.purple.withOpacity(0.8)
                                      : Colors.deepPurple.withOpacity(0.6),
                                  border: Border.all(
                                    color: defense.isPerfectGuardActive
                                        ? Colors.purpleAccent
                                        : Colors.deepPurple,
                                    width: 2,
                                  ),
                                  boxShadow: defense.isPerfectGuardActive
                                      ? [
                                          BoxShadow(
                                            color: Colors.purpleAccent,
                                            blurRadius: 20,
                                            spreadRadius: 2,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.security,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                    Text(
                                      'P.ガード',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          ],
        ),
      ),
    ));
  },
);
  }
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

// SkillButton widget
class SkillButton extends StatelessWidget {
  final CharacterSkill skill;
  final bool enabled;
  final int currentBP;
  final Duration? cooldownRemaining;
  final VoidCallback onTap;

  const SkillButton({
    Key? key,
    required this.skill,
    required this.enabled,
    required this.currentBP,
    this.cooldownRemaining,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isOnCooldown = cooldownRemaining != null && cooldownRemaining!.inSeconds > 0;
    final canAfford = currentBP >= skill.bpCost;
    
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: enabled 
              ? Colors.blue.withOpacity(0.8)
              : Colors.grey.withOpacity(0.5),
          border: Border.all(
            color: enabled ? Colors.lightBlue : Colors.grey,
            width: 2,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    skill.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: Text(
                '${skill.bpCost}',
                style: TextStyle(
                  color: canAfford ? Colors.yellow : Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (isOnCooldown)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '${cooldownRemaining!.inSeconds}s',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}