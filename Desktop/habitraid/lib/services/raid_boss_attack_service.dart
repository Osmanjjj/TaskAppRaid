import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../models/habit.dart';
import '../services/notification_service.dart';
import '../services/sound_manager.dart';
import 'monster_attack_service.dart';

// 攻撃タイプ
enum AttackType {
  areaOfEffect,    // 全体攻撃
  targeted,        // 単体攻撃
  punishment,      // 懲罰攻撃
  special,         // 必殺技
  timeBomb,        // 時限爆弾
  debuff,          // デバフ攻撃
}

// 攻撃クラス
class BossAttack {
  final String name;
  final AttackType type;
  final int baseDamage;
  final String description;
  final Color effectColor;
  final int chargeTime; // 秒
  
  const BossAttack({
    required this.name,
    required this.type,
    required this.baseDamage,
    required this.description,
    required this.effectColor,
    this.chargeTime = 3,
  });
}

class RaidBossAttackService extends ChangeNotifier {
  // シングルトンパターンを削除してdisposeエラーを解決
  RaidBossAttackService();

  // レイドボス攻撃サイクル
  static const Duration attackInterval = Duration(minutes: 3);
  Timer? _attackTimer;
  Timer? _chargeTimer;
  
  // ボスステータス
  String _currentBossName = "古代のドラゴン";
  int _bossMaxHp = 10000;
  int _bossCurrentHp = 10000;
  int _bossLevel = 1;
  bool _isCharging = false;
  BossAttack? _nextAttack;
  int _chargeTimeRemaining = 0;
  
  // HP割合を計算
  double get _bossHpPercentage => _bossMaxHp > 0 ? _bossCurrentHp / _bossMaxHp : 0.0;
  
  // プレイヤー管理
  Map<String, PlayerStatus> _players = {};
  String? _targetedPlayerId;
  
  // 攻撃パターン定義
  static const List<BossAttack> _attackPatterns = [
    BossAttack(
      name: "炎の息吹",
      type: AttackType.areaOfEffect,
      baseDamage: 15,
      description: "全プレイヤーに炎ダメージ",
      effectColor: Colors.orange,
      chargeTime: 3,
    ),
    BossAttack(
      name: "破壊の一撃",
      type: AttackType.targeted,
      baseDamage: 30,
      description: "最も貢献度の高いプレイヤーを狙い撃ち",
      effectColor: Colors.red,
      chargeTime: 5,
    ),
    BossAttack(
      name: "怠惰の裁き",
      type: AttackType.punishment,
      baseDamage: 25,
      description: "未完了タスクを持つプレイヤーに追加ダメージ",
      effectColor: Colors.purple,
      chargeTime: 4,
    ),
    BossAttack(
      name: "時空の歪み",
      type: AttackType.debuff,
      baseDamage: 10,
      description: "全員のシールドを半減させる",
      effectColor: Colors.indigo,
      chargeTime: 2,
    ),
  ];
  
  // 必殺技
  static const List<BossAttack> _specialAttacks = [
    BossAttack(
      name: "時の崩壊",
      type: AttackType.special,
      baseDamage: 40,
      description: "全員のストリークを-1日（防御可能）",
      effectColor: Colors.black,
      chargeTime: 10,
    ),
    BossAttack(
      name: "混沌の嵐",
      type: AttackType.special,
      baseDamage: 35,
      description: "ランダムで3人に大ダメージ",
      effectColor: Colors.deepPurple,
      chargeTime: 8,
    ),
  ];
  
  // ゲッター
  String get bossName => _currentBossName;
  int get bossMaxHp => _bossMaxHp;
  int get bossCurrentHp => _bossCurrentHp;
  double get bossHpPercentage => _bossCurrentHp / _bossMaxHp;
  bool get isCharging => _isCharging;
  BossAttack? get nextAttack => _nextAttack;
  int get chargeTimeRemaining => _chargeTimeRemaining;
  String? get targetedPlayerId => _targetedPlayerId;
  
  // 初期化
  Future<void> initialize() async {
    await _loadBossData();
    _startAttackCycle();
  }
  
  Future<void> _loadBossData() async {
    // Supabaseから現在のレイドボス情報を取得
    try {
      final response = await supabase
          .from('raid_bosses')
          .select()
          .eq('is_active', true)
          .single();
      
      if (response != null) {
        _currentBossName = response['name'] ?? '古代のドラゴン';
        _bossMaxHp = response['max_hp'] ?? 10000;
        _bossCurrentHp = response['current_hp'] ?? 10000;
        _bossLevel = response['level'] ?? 1;
        notifyListeners();
      }
    } catch (e) {
      print('レイドボス情報取得エラー: $e');
    }
  }
  
  // デバッグ用：即座に攻撃を発動
  void debugTriggerAttack() {
    print('デバッグ：攻撃準備開始');
    _prepareAttack();
    
    // チャージカウントダウン開始
    _chargeTimeRemaining = 3;
    notifyListeners();
    
    // カウントダウンタイマー
    _chargeTimer?.cancel();
    _chargeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _chargeTimeRemaining--;
      notifyListeners();
      print('デバッグ：カウントダウン $_chargeTimeRemaining');
      
      if (_chargeTimeRemaining <= 0) {
        timer.cancel();
        _executeAttack();
      }
    });
  }
  
  // 攻撃サイクル開始
  void _startAttackCycle() {
    _attackTimer?.cancel();
    _attackTimer = Timer.periodic(attackInterval, (timer) {
      if (_bossCurrentHp > 0) {
        _prepareAttack();
      }
    });
  }
  
  // 攻撃準備
  void _prepareAttack() {
    // HP基準で攻撃選択
    BossAttack selectedAttack;
    
    if (_bossHpPercentage <= 0.2) {
      // HP20%以下：必殺技
      selectedAttack = _specialAttacks[math.Random().nextInt(_specialAttacks.length)];
    } else if (_bossHpPercentage <= 0.5) {
      // HP50%以下：強力な攻撃多め
      final allAttacks = [..._attackPatterns, ..._specialAttacks.take(1)];
      selectedAttack = allAttacks[math.Random().nextInt(allAttacks.length)];
    } else {
      // 通常攻撃
      selectedAttack = _attackPatterns[math.Random().nextInt(_attackPatterns.length)];
    }
    
    _nextAttack = selectedAttack;
    _isCharging = true;
    _chargeTimeRemaining = selectedAttack.chargeTime;
    notifyListeners();
    
    print('デバッグ：攻撃選択 - ${selectedAttack.name} (タイプ: ${selectedAttack.type})');
    
    // ターゲット選定（単体攻撃の場合）
    if (selectedAttack.type == AttackType.targeted) {
      _selectTarget();
    }
    
    // 警告通知
    _sendAttackWarning(selectedAttack);
    
    // チャージカウントダウン
    _startChargeCountdown();
  }
  
  // ターゲット選定
  Future<void> _selectTarget() async {
    try {
      // 最も貢献度の高いプレイヤーを取得
      final response = await supabase
          .from('raid_participants')
          .select('user_id, damage_dealt')
          .order('damage_dealt', ascending: false)
          .limit(1)
          .single();
      
      if (response != null) {
        _targetedPlayerId = response['user_id'];
        notifyListeners();
      }
    } catch (e) {
      // ランダムに選択
      if (_players.isNotEmpty) {
        final randomIndex = math.Random().nextInt(_players.length);
        _targetedPlayerId = _players.keys.toList()[randomIndex];
      }
    }
  }
  
  // 攻撃警告
  void _sendAttackWarning(BossAttack attack) {
    // サウンド
    soundManager.playSE('error');
    soundManager.playHaptic(HapticType.heavy);
    
    // 通知
    String message = '⚠️ ${attack.name}の準備中！';
    if (attack.type == AttackType.targeted && _targetedPlayerId != null) {
      message += '\nターゲット: あなた！';
    }
    
    NotificationService.showNotification(
      title: 'レイドボスが攻撃準備中！',
      body: message,
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // チャージカウントダウン
  void _startChargeCountdown() {
    _chargeTimer?.cancel();
    _chargeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _chargeTimeRemaining--;
      notifyListeners();
      
      if (_chargeTimeRemaining <= 0) {
        timer.cancel();
        _executeAttack();
      }
    });
  }
  
  // 攻撃実行
  Future<void> _executeAttack() async {
    if (_nextAttack == null) return;
    
    final attack = _nextAttack!;
    _isCharging = false;
    
    switch (attack.type) {
      case AttackType.areaOfEffect:
        await _executeAreaAttack(attack);
        break;
      case AttackType.targeted:
        await _executeTargetedAttack(attack);
        break;
      case AttackType.punishment:
        await _executePunishmentAttack(attack);
        break;
      case AttackType.debuff:
        await _executeDebuffAttack(attack);
        break;
      case AttackType.special:
        await _executeSpecialAttack(attack);
        break;
      case AttackType.timeBomb:
        await _executeTimeBombAttack(attack);
        break;
    }
    
    _nextAttack = null;
    _targetedPlayerId = null;
    notifyListeners();
  }
  
  // 全体攻撃
  Future<void> _executeAreaAttack(BossAttack attack) async {
    final damage = _calculateDamage(attack.baseDamage);
    
    // 全プレイヤーにダメージ
    for (final playerId in _players.keys) {
      await _damagePlayer(playerId, damage);
    }
    
    // エフェクト
    await soundManager.playSE('special');
    
    // 通知
    NotificationService.showNotification(
      title: '💥 ${attack.name}！',
      body: '全員に${damage}ダメージ！',
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // 単体攻撃
  Future<void> _executeTargetedAttack(BossAttack attack) async {
    if (_targetedPlayerId == null) return;
    
    final damage = _calculateDamage(attack.baseDamage * 1.5);
    await _damagePlayer(_targetedPlayerId!, damage.toInt());
    
    // エフェクト
    await soundManager.playSE('critical');
    
    // 通知
    NotificationService.showNotification(
      title: '🎯 ${attack.name}！',
      body: 'ターゲットに${damage}ダメージ！',
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // 懲罰攻撃
  Future<void> _executePunishmentAttack(BossAttack attack) async {
    // 未完了タスクを持つプレイヤーを取得
    final slackers = await _getPlayersWithIncompleteTasks();
    
    for (final playerId in slackers) {
      final damage = _calculateDamage(attack.baseDamage * 2);
      await _damagePlayer(playerId, damage);
    }
    
    // エフェクト
    await soundManager.playSE('damage');
    
    // 通知
    NotificationService.showNotification(
      title: '⚡ ${attack.name}！',
      body: '未完了タスクを持つプレイヤーに追加ダメージ！',
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // デバフ攻撃
  Future<void> _executeDebuffAttack(BossAttack attack) async {
    // 全プレイヤーのシールドを半減
    for (final playerId in _players.keys) {
      final player = _players[playerId]!;
      player.shield = (player.shield * 0.5).toInt();
    }
    
    final damage = _calculateDamage(attack.baseDamage);
    for (final playerId in _players.keys) {
      await _damagePlayer(playerId, damage);
    }
    
    notifyListeners();
    
    // 通知
    NotificationService.showNotification(
      title: '🌀 ${attack.name}！',
      body: '全員のシールドが半減！',
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // 必殺技
  Future<void> _executeSpecialAttack(BossAttack attack) async {
    if (attack.name == "時の崩壊") {
      // ストリーク減少攻撃（防御可能）
      for (final playerId in _players.keys) {
        final player = _players[playerId]!;
        if (player.shield < 50) {
          // シールド不足の場合、ストリーク減少
          await _reducePlayerStreak(playerId, 1);
        }
      }
    } else if (attack.name == "混沌の嵐") {
      // ランダム3人に大ダメージ
      final targets = _selectRandomPlayers(3);
      final damage = _calculateDamage(attack.baseDamage);
      
      for (final playerId in targets) {
        await _damagePlayer(playerId, damage);
      }
    }
    
    // エフェクト
    await soundManager.playCompoundEffect(CompoundEffect.levelUp);
    
    // 通知
    NotificationService.showNotification(
      title: '🔥 必殺技発動！',
      body: attack.description,
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
    );
  }
  
  // 時限爆弾攻撃
  Future<void> _executeTimeBombAttack(BossAttack attack) async {
    // 時限爆弾を設置
    final bombId = DateTime.now().millisecondsSinceEpoch.toString();
    final detonationTime = DateTime.now().add(Duration(minutes: 5));
    
    // プレイヤーに警告
    NotificationService.showNotification(
      title: '💣 時限爆弾設置！',
      body: '5分後に爆発！タスクを3つ完了して解除しよう！',
      id: bombId.hashCode,
      payload: 'time_bomb:$bombId',
    );
    
    // サウンドエフェクト
    await soundManager.playSE('error');
    soundManager.playHaptic(HapticType.heavy);
    
    // データベースに爆弾情報を保存
    try {
      await supabase.from('time_bombs').insert({
        'id': bombId,
        'boss_id': _currentBossName,
        'damage': attack.baseDamage,
        'detonation_time': detonationTime.toIso8601String(),
        'defuse_requirement': 3, // 3タスク完了で解除
        'is_active': true,
      });
    } catch (e) {
      print('時限爆弾保存エラー: $e');
    }
    
    // カウントダウン開始
    Timer.periodic(Duration(minutes: 1), (timer) async {
      final remaining = detonationTime.difference(DateTime.now()).inMinutes;
      
      if (remaining <= 0) {
        timer.cancel();
        await _detonateBomb(bombId, attack);
      } else if (remaining == 1) {
        // 1分前警告
        NotificationService.showNotification(
          title: '⚠️ 爆発まで1分！',
          body: '急いでタスクを完了しよう！',
          id: '$bombId-warning'.hashCode,
        );
      }
    });
  }
  
  // 爆弾爆発処理
  Future<void> _detonateBomb(String bombId, BossAttack attack) async {
    try {
      // 爆弾がまだアクティブか確認
      final bombResponse = await supabase
          .from('time_bombs')
          .select()
          .eq('id', bombId)
          .single();
      
      if (bombResponse['is_active'] != true) {
        return; // 既に解除済み
      }
      
      // 完了タスク数を確認
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final logsResponse = await supabase
            .from('habit_logs')
            .select()
            .eq('user_id', userId)
            .gte('completed_at', DateTime.now().subtract(Duration(minutes: 5)).toIso8601String());
        
        final completedTasks = (logsResponse as List).length;
        
        if (completedTasks >= 3) {
          // 爆弾解除成功
          await _defuseBomb(bombId);
          return;
        }
      }
      
      // 爆発ダメージ
      final damage = _calculateDamage(attack.baseDamage * 2); // 2倍ダメージ
      
      // 全プレイヤーにダメージ
      for (final playerId in _players.keys) {
        await _damagePlayer(playerId, damage);
      }
      
      // エフェクト
      await soundManager.playCompoundEffect(CompoundEffect.levelUp);
      
      // 通知
      NotificationService.showNotification(
        title: '💥 時限爆弾爆発！',
        body: '全員に${damage}の大ダメージ！',
        id: '$bombId-explode'.hashCode,
      );
      
      // 爆弾を非アクティブ化
      await supabase
          .from('time_bombs')
          .update({'is_active': false})
          .eq('id', bombId);
      
    } catch (e) {
      print('爆弾爆発処理エラー: $e');
    }
  }
  
  // 爆弾解除処理
  Future<void> _defuseBomb(String bombId) async {
    try {
      await supabase
          .from('time_bombs')
          .update({'is_active': false, 'defused': true})
          .eq('id', bombId);
      
      // 解除成功通知
      NotificationService.showNotification(
        title: '✨ 爆弾解除成功！',
        body: 'タスク完了により時限爆弾を解除しました！',
        id: '$bombId-defused'.hashCode,
      );
      
      await soundManager.playSE('success');
      
      // 報酬付与
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final crystalResponse = await supabase
            .from('crystals')
            .select('amount')
            .eq('user_id', userId)
            .single();
        
        final currentAmount = crystalResponse['amount'] ?? 0;
        await supabase
            .from('crystals')
            .update({'amount': currentAmount + 5})
            .eq('user_id', userId);
      }
    } catch (e) {
      print('爆弾解除処理エラー: $e');
    }
  }
  
  // ダメージ計算
  int _calculateDamage(num baseDamage) {
    final random = math.Random();
    final variance = 0.8 + (random.nextDouble() * 0.4); // 80%-120%
    final levelMultiplier = 1 + (_bossLevel * 0.1);
    return (baseDamage * variance * levelMultiplier).toInt();
  }
  
  // プレイヤーへのダメージ
  Future<void> _damagePlayer(String playerId, int damage) async {
    final monsterService = MonsterAttackService();
    
    // シールドで防御
    int finalDamage = damage;
    if (monsterService.shieldPoints > 0) {
      final absorbed = math.min(monsterService.shieldPoints, damage);
      finalDamage = damage - absorbed;
      // シールド減少はMonsterAttackServiceで処理
    }
    
    if (finalDamage > 0) {
      // HPダメージ
      // MonsterAttackServiceを通じて処理
    }
  }
  
  // 未完了タスクを持つプレイヤー取得
  Future<List<String>> _getPlayersWithIncompleteTasks() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await supabase
          .from('habits')
          .select('id')
          .eq('user_id', userId)
          .eq('is_active', true);
      
      final habits = (response as List).map((e) => Habit.fromJson(e)).toList();
      final incompletePlayers = <String>[];
      
      for (final habit in habits) {
        if (!habit.isCompletedToday) {
          incompletePlayers.add(userId);
          break;
        }
      }
      
      return incompletePlayers;
    } catch (e) {
      return [];
    }
  }
  
  // ランダムプレイヤー選択
  List<String> _selectRandomPlayers(int count) {
    final playerIds = _players.keys.toList();
    playerIds.shuffle();
    return playerIds.take(math.min(count, playerIds.length)).toList();
  }
  
  // ストリーク減少
  Future<void> _reducePlayerStreak(String playerId, int days) async {
    try {
      // 現在のストリーク情報を取得
      final streaksResponse = await supabase
          .from('habit_streaks')
          .select()
          .eq('user_id', playerId);
      
      if (streaksResponse == null || (streaksResponse as List).isEmpty) {
        return;
      }
      
      // 各習慣のストリークを減少
      for (final streak in streaksResponse) {
        final currentStreak = streak['current_streak'] ?? 0;
        final newStreak = math.max(0, currentStreak - days);
        
        await supabase
            .from('habit_streaks')
            .update({
              'current_streak': newStreak,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', streak['id']);
        
        // ストリークが途切れた場合の通知
        if (currentStreak > 0 && newStreak == 0) {
          final habitResponse = await supabase
              .from('habits')
              .select('title')
              .eq('id', streak['habit_id'])
              .single();
          
          NotificationService.showNotification(
            title: '💔 ストリーク終了',
            body: '「${habitResponse['title']}」のストリークが途切れました',
            id: streak['id'].hashCode,
          );
        }
      }
      
      // ペナルティ履歴を記録
      await supabase.from('penalty_history').insert({
        'user_id': playerId,
        'penalty_type': 'streak_reduction',
        'penalty_value': days,
        'reason': 'boss_attack',
        'applied_at': DateTime.now().toIso8601String(),
      });
      
      // ユーザーテーブルの総ストリークも更新
      final userResponse = await supabase
          .from('users')
          .select('total_streak')
          .eq('id', playerId)
          .single();
      
      if (userResponse != null) {
        final currentTotal = userResponse['total_streak'] ?? 0;
        final newTotal = math.max(0, currentTotal - days);
        
        await supabase
            .from('users')
            .update({'total_streak': newTotal})
            .eq('id', playerId);
      }
      
      print('ストリーク減少処理完了: $playerId - $days日減少');
      
    } catch (e) {
      print('ストリーク減少エラー: $e');
    }
  }
  
  // プレイヤー登録
  void registerPlayer(String playerId) {
    if (!_players.containsKey(playerId)) {
      _players[playerId] = PlayerStatus(
        playerId: playerId,
        hp: 100,
        maxHp: 100,
        shield: 0,
      );
      notifyListeners();
    }
  }
  
  // プレイヤー削除
  void unregisterPlayer(String playerId) {
    _players.remove(playerId);
    notifyListeners();
  }
  
  // クリーンアップ
  void dispose() {
    _attackTimer?.cancel();
    _chargeTimer?.cancel();
    super.dispose();
  }
}

// プレイヤーステータス
class PlayerStatus {
  final String playerId;
  int hp;
  int maxHp;
  int shield;
  
  PlayerStatus({
    required this.playerId,
    required this.hp,
    required this.maxHp,
    required this.shield,
  });
}