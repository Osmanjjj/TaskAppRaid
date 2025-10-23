import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/monster_attack_service.dart';
import '../services/sound_manager.dart';
import '../services/notification_service.dart';

class PlayerDefenseService extends ChangeNotifier {
  // Remove singleton pattern to fix dispose issues
  PlayerDefenseService();
  
  // 防御ステータス
  bool _isDefending = false;
  bool _isPerfectGuardActive = false;
  double _dodgeChance = 0.0;
  double _damageReduction = 0.0;
  int _teamSupportPoints = 0;
  
  // 防御スキル
  bool _hasShieldWall = false;
  bool _hasCounter = false;
  bool _hasTeamShield = false;
  
  // タイミング
  Timer? _perfectGuardTimer;
  Timer? _defenseBuffTimer;
  
  // ゲッター
  bool get isDefending => _isDefending;
  bool get isPerfectGuardActive => _isPerfectGuardActive;
  double get dodgeChance => _dodgeChance;
  double get damageReduction => _damageReduction;
  int get teamSupportPoints => _teamSupportPoints;
  
  // シールド計算
  Future<int> calculateShield(String userId) async {
    int baseShield = 100;
    
    try {
      // 連続達成日数でシールド強化
      final streakResponse = await supabase
          .from('user_streaks')
          .select('current_streak')
          .eq('user_id', userId)
          .single();
      
      final currentStreak = streakResponse['current_streak'] ?? 0;
      final streakBonus = currentStreak * 10;
      
      // 今日のタスク完了率
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .eq('is_active', true);
      
      final totalHabits = (habitsResponse as List).length;
      final completedResponse = await supabase
          .from('habit_logs')
          .select()
          .eq('user_id', userId)
          .gte('completed_at', DateTime.now().subtract(Duration(days: 1)).toIso8601String());
      
      final completedHabits = (completedResponse as List).length;
      final completionRate = totalHabits > 0 ? completedHabits / totalHabits : 0.0;
      final completionBonus = (completionRate * 200).toInt();
      
      // チームメンバーからの支援
      final supportBonus = _teamSupportPoints;
      
      // 防御スキルボーナス
      final skillBonus = _hasShieldWall ? 50 : 0;
      
      final totalShield = baseShield + streakBonus + completionBonus + supportBonus + skillBonus;
      return totalShield.toInt();
    } catch (e) {
      print('シールド計算エラー: $e');
      return baseShield;
    }
  }
  
  // 完全回避チェック
  Future<bool> checkPerfectDodge(String userId) async {
    try {
      // 全タスク完了チェック
      final habitsResponse = await supabase
          .from('habits')
          .select('id')
          .eq('user_id', userId)
          .eq('is_active', true);
      
      final habitIds = (habitsResponse as List).map((h) => h['id']).toList();
      
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      final logsResponse = await supabase
          .from('habit_logs')
          .select('habit_id')
          .eq('user_id', userId)
          .gte('completed_at', todayStart.toIso8601String());
      
      final completedIds = (logsResponse as List).map((l) => l['habit_id']).toSet();
      
      // 全タスク完了の場合100%回避
      if (habitIds.every((id) => completedIds.contains(id))) {
        return true;
      }
      
      // 早朝達成ボーナス
      final morningCutoff = DateTime(today.year, today.month, today.day, 9, 0);
      if (DateTime.now().isBefore(morningCutoff)) {
        final earlyLogsResponse = await supabase
            .from('habit_logs')
            .select()
            .eq('user_id', userId)
            .gte('completed_at', todayStart.toIso8601String())
            .lt('completed_at', morningCutoff.toIso8601String());
        
        if ((earlyLogsResponse as List).isNotEmpty) {
          _dodgeChance += 0.5; // 50%回避率UP
        }
      }
      
      return false;
    } catch (e) {
      print('回避チェックエラー: $e');
      return false;
    }
  }
  
  // 防御アクション実行
  Future<DefenseResult> executeDefenseAction(int incomingDamage) async {
    int finalDamage = incomingDamage;
    bool dodged = false;
    bool perfectGuard = false;
    bool countered = false;
    
    // 完全回避チェック
    final userId = supabase.auth.currentUser?.id;
    if (userId != null && await checkPerfectDodge(userId)) {
      dodged = true;
      finalDamage = 0;
      
      // 回避成功エフェクト
      await soundManager.playSE('critical');
      await NotificationService.showNotification(
        title: '✨ 完全回避！',
        body: '全タスク完了により攻撃を回避しました！',
      );
    } else {
      // 通常回避チャンス
      final random = math.Random();
      if (random.nextDouble() < _dodgeChance) {
        dodged = true;
        finalDamage = 0;
        
        await soundManager.playSE('critical');
        await NotificationService.showNotification(
          title: '🎯 回避成功！',
          body: '攻撃をかわしました！',
        );
      }
    }
    
    // 回避失敗時のダメージ軽減
    if (!dodged && finalDamage > 0) {
      // パーフェクトガード
      if (_isPerfectGuardActive) {
        perfectGuard = true;
        finalDamage = (finalDamage * 0.1).toInt(); // 90%軽減
        countered = _hasCounter;
        
        await soundManager.playSE('special');
        await NotificationService.showNotification(
          title: '🛡️ パーフェクトガード！',
          body: countered ? 'カウンター攻撃発動！' : 'ダメージを90%軽減！',
        );
      } else {
        // 通常のダメージ軽減
        finalDamage = (finalDamage * (1 - _damageReduction)).toInt();
        
        // 仲間の応援による軽減
        if (_teamSupportPoints > 0) {
          final teamReduction = math.min(0.2, _teamSupportPoints * 0.01);
          finalDamage = (finalDamage * (1 - teamReduction)).toInt();
        }
        
        // 防御スキル
        if (_hasShieldWall && _isDefending) {
          finalDamage = (finalDamage * 0.5).toInt(); // 50%軽減
        }
      }
    }
    
    return DefenseResult(
      originalDamage: incomingDamage,
      finalDamage: finalDamage,
      dodged: dodged,
      perfectGuard: perfectGuard,
      countered: countered,
      reduction: incomingDamage > 0 ? 1 - (finalDamage / incomingDamage) : 0,
    );
  }
  
  // 防御モード切り替え
  void toggleDefenseMode() {
    _isDefending = !_isDefending;
    
    if (_isDefending) {
      _damageReduction = 0.2; // 基本20%軽減
      soundManager.playSE('open');
    } else {
      _damageReduction = 0.0;
      soundManager.playSE('close');
    }
    
    notifyListeners();
  }
  
  // パーフェクトガード発動
  void activatePerfectGuard() {
    if (_isPerfectGuardActive) return;
    
    _isPerfectGuardActive = true;
    notifyListeners();
    
    soundManager.playSE('special');
    soundManager.playHaptic(HapticType.heavy);
    
    // 3秒間有効
    _perfectGuardTimer?.cancel();
    _perfectGuardTimer = Timer(const Duration(seconds: 3), () {
      _isPerfectGuardActive = false;
      notifyListeners();
    });
  }
  
  // チームサポート受け取り
  void receiveTeamSupport(int supportPoints) {
    _teamSupportPoints += supportPoints;
    notifyListeners();
    
    soundManager.playSE('coin');
    
    // 30秒間有効
    _defenseBuffTimer?.cancel();
    _defenseBuffTimer = Timer(const Duration(seconds: 30), () {
      _teamSupportPoints = 0;
      notifyListeners();
    });
  }
  
  // 防御スキル習得
  void unlockDefenseSkill(DefenseSkillType skill) {
    switch (skill) {
      case DefenseSkillType.shieldWall:
        _hasShieldWall = true;
        break;
      case DefenseSkillType.counter:
        _hasCounter = true;
        break;
      case DefenseSkillType.teamShield:
        _hasTeamShield = true;
        break;
    }
    notifyListeners();
  }
  
  // カウンター攻撃
  Future<int> executeCounter() async {
    if (!_hasCounter || !_isPerfectGuardActive) return 0;
    
    // カウンターダメージ計算
    final monsterService = MonsterAttackService();
    final counterDamage = 20 + math.Random().nextInt(11);
    
    await soundManager.playSE('attack');
    
    return counterDamage;
  }
  
  // チームシールド展開
  Future<void> deployTeamShield(List<String> teamMemberIds) async {
    if (!_hasTeamShield) return;
    
    // チーム全員にシールド付与
    for (final memberId in teamMemberIds) {
      // Supabaseにシールド情報を保存
      await supabase.from('team_shields').upsert({
        'user_id': memberId,
        'shield_amount': 30,
        'expires_at': DateTime.now().add(Duration(minutes: 5)).toIso8601String(),
      });
    }
    
    await soundManager.playCompoundEffect(CompoundEffect.taskComplete);
    await NotificationService.showNotification(
      title: '🛡️ チームシールド展開！',
      body: 'チーム全員に防御シールドを付与しました',
    );
  }
  
  // ステータスリセット
  void resetDefenseStats() {
    _isDefending = false;
    _isPerfectGuardActive = false;
    _dodgeChance = 0.0;
    _damageReduction = 0.0;
    _teamSupportPoints = 0;
    notifyListeners();
  }
  
  @override
  void dispose() {
    _perfectGuardTimer?.cancel();
    _defenseBuffTimer?.cancel();
    super.dispose();
  }
}

// 防御結果
class DefenseResult {
  final int originalDamage;
  final int finalDamage;
  final bool dodged;
  final bool perfectGuard;
  final bool countered;
  final double reduction;
  
  DefenseResult({
    required this.originalDamage,
    required this.finalDamage,
    required this.dodged,
    required this.perfectGuard,
    required this.countered,
    required this.reduction,
  });
  
  // ガードしたかどうかを判定するヘルパープロパティ
  bool get blocked => reduction > 0 || perfectGuard;
}

// 防御スキルタイプ
enum DefenseSkillType {
  shieldWall,  // シールドウォール
  counter,     // カウンター
  teamShield,  // チームシールド
}