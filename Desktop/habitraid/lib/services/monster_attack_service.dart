import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sound_manager.dart';
import '../main.dart';
import '../models/habit.dart';
import '../services/notification_service.dart';
import '../models/habit.dart';

class MonsterAttackService extends ChangeNotifier {
  // Remove singleton pattern to fix dispose issues
  MonsterAttackService();

  final SoundManager _soundManager = SoundManager();

  // プレイヤーステータス
  int _playerHp = 100;
  int _maxHp = 100;
  int _shieldPoints = 0;
  final int _maxShield = 50;
  bool _isDefending = false;
  
  // モンスター攻撃管理
  Timer? _attackTimer;
  Timer? _warningTimer;
  DateTime? _nextAttackTime;
  bool _isAttackPending = false;
  int _attackDamage = 0;
  String _attackType = 'normal';
  
  // 統計
  int _totalDamageTaken = 0;
  int _attacksDefended = 0;
  int _perfectDefenses = 0;
  int _lastDamage = 0;
  
  // ゲッター
  int get playerHp => _playerHp;
  int get maxHp => _maxHp;
  int get shieldPoints => _shieldPoints;
  int get maxShield => _maxShield;
  bool get isDefending => _isDefending;
  DateTime? get nextAttackTime => _nextAttackTime;
  bool get isAttackPending => _isAttackPending;
  String get attackType => _attackType;
  double get hpPercentage => _playerHp / _maxHp;
  double get shieldPercentage => _shieldPoints / _maxShield;
  int get lastDamage => _lastDamage;

  // 初期化
  Future<void> initialize() async {
    await _loadPlayerStats();
    _startAttackCycle();
  }

  Future<void> _loadPlayerStats() async {
    final prefs = await SharedPreferences.getInstance();
    _playerHp = prefs.getInt('player_hp') ?? 100;
    _maxHp = prefs.getInt('max_hp') ?? 100;
    _shieldPoints = prefs.getInt('shield_points') ?? 0;
    notifyListeners();
  }

  Future<void> _savePlayerStats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('player_hp', _playerHp);
    await prefs.setInt('max_hp', _maxHp);
    await prefs.setInt('shield_points', _shieldPoints);
  }

  // 攻撃サイクル開始（パブリック）
  void startAttackCycle() {
    _startAttackCycle();
  }
  
  // 攻撃サイクル開始（プライベート）
  void _startAttackCycle() {
    _scheduleNextAttack();
  }

  void _scheduleNextAttack() {
    _attackTimer?.cancel();
    
    // 次の攻撃時刻を設定（3分後）
    _nextAttackTime = DateTime.now().add(const Duration(minutes: 3));
    _isAttackPending = false;
    notifyListeners();

    // 警告タイマー（攻撃30秒前）
    _warningTimer = Timer(const Duration(seconds: 150), () {
      _sendAttackWarning();
    });

    // 攻撃タイマー
    _attackTimer = Timer(const Duration(minutes: 3), () {
      _executeMonsterAttack();
    });
  }

  // 攻撃警告
  void _sendAttackWarning() {
    _isAttackPending = true;
    _determineAttackType();
    notifyListeners();

    // 通知送信
    NotificationService.showMonsterAttackWarning(
      attackType: _attackType,
      damage: _attackDamage,
    );

    // サウンド
    _soundManager.playSE('error');
    _soundManager.playHaptic(HapticType.medium);
  }

  // 攻撃タイプ決定
  void _determineAttackType() {
    final random = math.Random();
    final roll = random.nextDouble();
    
    if (roll < 0.6) {
      _attackType = 'normal';
      _attackDamage = 10 + random.nextInt(6);
    } else if (roll < 0.85) {
      _attackType = 'strong';
      _attackDamage = 20 + random.nextInt(11);
    } else {
      _attackType = 'special';
      _attackDamage = 30 + random.nextInt(16);
    }
  }

  // モンスター攻撃実行
  Future<void> _executeMonsterAttack() async {
    // 未完了タスクをチェック
    final incompleteTasks = await _getIncompleteTasks();
    final attackMultiplier = 1.0 + (incompleteTasks.length * 0.2);
    
    // ダメージ計算
    int finalDamage = (_attackDamage * attackMultiplier).round();
    
    // シールドで防御
    if (_shieldPoints > 0) {
      final shieldAbsorb = math.min(_shieldPoints, finalDamage);
      _shieldPoints -= shieldAbsorb;
      finalDamage -= shieldAbsorb;
      
      if (finalDamage == 0) {
        _perfectDefenses++;
        await _soundManager.playSE('critical');
      }
    }
    
    // HPダメージ
    if (finalDamage > 0) {
      _playerHp = math.max(0, _playerHp - finalDamage);
      _totalDamageTaken += finalDamage;
      _lastDamage = finalDamage;  // 最後のダメージを記録
      
      // ダメージエフェクト
      await _soundManager.playSE('damage');
      await _soundManager.playHaptic(HapticType.heavy);
      
      // 通知
      NotificationService.showNotification(
        title: '💥 モンスターの攻撃！',
        body: '$finalDamageダメージを受けました！ (HP: $_playerHp/$_maxHp)',
      );
    } else {
      _attacksDefended++;
      _lastDamage = 0;  // ダメージなし
      
      // 防御成功通知
      NotificationService.showNotification(
        title: '🛡️ 防御成功！',
        body: 'シールドで攻撃を完全に防ぎました！',
      );
    }
    
    await _savePlayerStats();
    notifyListeners();
    
    // HPが0になった場合
    if (_playerHp <= 0) {
      await _handleDefeat();
    } else {
      // 次の攻撃をスケジュール
      _scheduleNextAttack();
    }
  }

  // 未完了タスク取得
  Future<List<Habit>> _getIncompleteTasks() async {
    try {
      // Supabaseから直接習慣を取得
      final userId = await SharedPreferences.getInstance().then((prefs) => prefs.getString('user_id'));
      if (userId == null) return [];
      
      final response = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .eq('is_active', true);
      
      final habits = (response as List).map((e) => Habit.fromJson(e)).toList();
      final now = DateTime.now();
      return habits.where((habit) {
        // 今日完了すべきだが未完了のタスク
        return !habit.isCompletedToday && 
               habit.nextDueDate != null &&
               habit.nextDueDate!.isBefore(now);
      }).toList();
    } catch (e) {
      // Error getting incomplete tasks: $e
      return [];
    }
  }

  // 敗北処理
  Future<void> _handleDefeat() async {
    _attackTimer?.cancel();
    _warningTimer?.cancel();
    
    await _soundManager.playSE('defeat');
    
    NotificationService.showDefeatNotification();
    
    notifyListeners();
  }

  // 習慣完了時の処理
  Future<void> onHabitCompleted({bool isPerfect = false}) async {
    // シールド獲得
    int shieldGain = isPerfect ? 15 : 10;
    _shieldPoints = math.min(_maxShield, _shieldPoints + shieldGain);
    
    // HP回復（連続完了ボーナス）
    if (isPerfect) {
      _playerHp = math.min(_maxHp, _playerHp + 5);
    }
    
    // 倒された状態から復活
    if (_playerHp <= 0) {
      await revive();
    }
    
    await _savePlayerStats();
    notifyListeners();
    
    // サウンド
    await _soundManager.playSE('task_complete');
  }

  // 復活
  Future<void> revive() async {
    _playerHp = _maxHp ~/ 2; // 半分のHPで復活
    _shieldPoints = 0;
    
    await _savePlayerStats();
    _scheduleNextAttack();
    notifyListeners();
    
    await _soundManager.playCompoundEffect(CompoundEffect.levelUp);
    
    NotificationService.showReviveNotification();
  }
  
  // 復活（パブリックメソッド）
  void revivePlayer() {
    revive();
  }

  // アイテム使用
  Future<void> useHealingItem(int healAmount) async {
    _playerHp = math.min(_maxHp, _playerHp + healAmount);
    await _savePlayerStats();
    notifyListeners();
    
    await _soundManager.playSE('item');
  }

  Future<void> useShieldPotion(int shieldAmount) async {
    _shieldPoints = math.min(_maxShield, _shieldPoints + shieldAmount);
    await _savePlayerStats();
    notifyListeners();
    
    await _soundManager.playSE('crystal');
  }

  // 防御モード切り替え
  void toggleDefenseMode() {
    _isDefending = !_isDefending;
    notifyListeners();
    
    if (_isDefending) {
      _soundManager.playSE('open');
    } else {
      _soundManager.playSE('close');
    }
  }

  // 統計取得
  Map<String, dynamic> getStats() {
    return {
      'totalDamageTaken': _totalDamageTaken,
      'attacksDefended': _attacksDefended,
      'perfectDefenses': _perfectDefenses,
      'survivalRate': _playerHp > 0 ? (_playerHp / _maxHp * 100).toStringAsFixed(1) : '0',
    };
  }

  // クリーンアップ
  @override
  void dispose() {
    _attackTimer?.cancel();
    _warningTimer?.cancel();
    super.dispose();
  }
}