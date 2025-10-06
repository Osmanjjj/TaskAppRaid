import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/sound_manager.dart';
import '../services/notification_service.dart';
import '../services/player_defense_service.dart';

class TeamSupportService extends ChangeNotifier {
  static final TeamSupportService _instance = TeamSupportService._internal();
  factory TeamSupportService() => _instance;
  TeamSupportService._internal();
  
  // チーム情報
  List<TeamMember> _teamMembers = [];
  String? _currentGuildId;
  bool _isInTeam = false;
  
  // サポート状態
  int _supportPointsReceived = 0;
  int _supportPointsSent = 0;
  bool _hasActiveShield = false;
  DateTime? _shieldExpiry;
  
  // サポートスキル
  bool _hasTeamHeal = false;
  bool _hasSyncAttack = false;
  bool _hasEmergencyShield = false;
  
  // タイマー
  Timer? _supportCooldownTimer;
  bool _canSendSupport = true;
  
  // ゲッター
  List<TeamMember> get teamMembers => _teamMembers;
  bool get isInTeam => _isInTeam;
  int get supportPointsReceived => _supportPointsReceived;
  int get supportPointsSent => _supportPointsSent;
  bool get hasActiveShield => _hasActiveShield && 
      (_shieldExpiry?.isAfter(DateTime.now()) ?? false);
  bool get canSendSupport => _canSendSupport;
  
  // チーム参加
  Future<void> joinTeam(String guildId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // ギルドメンバー情報取得
      final response = await supabase
          .from('guild_members')
          .select('''
            user_id,
            contribution_points,
            users!inner(
              id,
              display_name,
              avatar_url
            ),
            characters!inner(
              level,
              current_hp,
              max_hp
            )
          ''')
          .eq('guild_id', guildId);
      
      _teamMembers = (response as List).map((data) {
        return TeamMember(
          userId: data['user_id'],
          displayName: data['users']['display_name'] ?? 'Unknown',
          avatarUrl: data['users']['avatar_url'],
          level: data['characters']['level'] ?? 1,
          currentHp: data['characters']['current_hp'] ?? 100,
          maxHp: data['characters']['max_hp'] ?? 100,
          contributionPoints: data['contribution_points'] ?? 0,
        );
      }).toList();
      
      _currentGuildId = guildId;
      _isInTeam = true;
      
      notifyListeners();
      
      // チーム参加通知
      await NotificationService.showNotification(
        title: '👥 チーム参加',
        body: '${_teamMembers.length}人のチームに参加しました！',
      );
      
      // リアルタイム更新を開始
      _startRealtimeUpdates(guildId);
      
    } catch (e) {
      print('チーム参加エラー: $e');
    }
  }
  
  // 支援を送る
  Future<void> sendSupport(String targetUserId, SupportType type) async {
    if (!_canSendSupport) return;
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      int supportValue = 0;
      String supportName = '';
      String effectColor = '🟦';
      
      switch (type) {
        case SupportType.heal:
          supportValue = 30;
          supportName = '回復';
          effectColor = '💚';
          break;
        case SupportType.shield:
          supportValue = 20;
          supportName = 'シールド';
          effectColor = '🛡️';
          break;
        case SupportType.attackBoost:
          supportValue = 15;
          supportName = '攻撃力UP';
          effectColor = '⚔️';
          break;
        case SupportType.defenseBoost:
          supportValue = 25;
          supportName = '防御力UP';
          effectColor = '🛡️';
          break;
      }
      
      // サポート情報を送信
      await supabase.from('team_supports').insert({
        'sender_id': userId,
        'receiver_id': targetUserId,
        'guild_id': _currentGuildId,
        'support_type': type.toString().split('.').last,
        'support_value': supportValue,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      _supportPointsSent += supportValue;
      _canSendSupport = false;
      notifyListeners();
      
      // クールダウン開始（30秒）
      _supportCooldownTimer?.cancel();
      _supportCooldownTimer = Timer(const Duration(seconds: 30), () {
        _canSendSupport = true;
        notifyListeners();
      });
      
      // エフェクト再生
      await soundManager.playSE('heal');
      await soundManager.playHaptic(HapticType.light);
      
      // 通知
      await NotificationService.showNotification(
        title: '$effectColor $supportName送信',
        body: '仲間に$supportNameを送りました（$supportValue ポイント）',
      );
      
    } catch (e) {
      print('サポート送信エラー: $e');
    }
  }
  
  // 支援を受け取る
  Future<void> receiveSupport(Map<String, dynamic> supportData) async {
    try {
      final type = _parseSupportType(supportData['support_type']);
      final value = supportData['support_value'] as int;
      final senderName = await _getSenderName(supportData['sender_id']);
      
      _supportPointsReceived += value;
      
      // 防御サービスに通知
      if (type == SupportType.shield || type == SupportType.defenseBoost) {
        PlayerDefenseService().receiveTeamSupport(value);
      }
      
      // シールドの場合は有効期限を設定
      if (type == SupportType.shield) {
        _hasActiveShield = true;
        _shieldExpiry = DateTime.now().add(Duration(minutes: 5));
      }
      
      notifyListeners();
      
      // エフェクト再生
      await soundManager.playCompoundEffect(CompoundEffect.powerUp);
      
      // 通知
      String effectIcon = _getEffectIcon(type);
      await NotificationService.showNotification(
        title: '$effectIcon サポート受信',
        body: '$senderNameから支援を受けました（+$value）',
      );
      
    } catch (e) {
      print('サポート受信エラー: $e');
    }
  }
  
  // 全体支援発動
  Future<void> activateTeamWideSupport() async {
    if (!_isInTeam || _teamMembers.isEmpty) return;
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // 全メンバーに支援を送信
      for (final member in _teamMembers) {
        if (member.userId != userId) {
          await supabase.from('team_supports').insert({
            'sender_id': userId,
            'receiver_id': member.userId,
            'guild_id': _currentGuildId,
            'support_type': 'team_wide_heal',
            'support_value': 20,
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      }
      
      // エフェクト
      await soundManager.playCompoundEffect(CompoundEffect.levelUp);
      
      await NotificationService.showNotification(
        title: '🌟 全体支援発動！',
        body: 'チーム全員に回復を送りました',
      );
      
    } catch (e) {
      print('全体支援エラー: $e');
    }
  }
  
  // 緊急シールド発動
  Future<void> activateEmergencyShield(String targetUserId) async {
    if (!_hasEmergencyShield) return;
    
    try {
      // 強力なシールドを付与
      await supabase.from('team_shields').upsert({
        'user_id': targetUserId,
        'shield_amount': 100,
        'expires_at': DateTime.now().add(Duration(minutes: 10)).toIso8601String(),
      });
      
      await soundManager.playSE('special');
      
      await NotificationService.showNotification(
        title: '🆘 緊急シールド発動',
        body: '仲間に緊急シールドを展開しました',
      );
      
    } catch (e) {
      print('緊急シールドエラー: $e');
    }
  }
  
  // 同期攻撃
  Future<int> performSyncAttack(int baseDamage) async {
    if (!_hasSyncAttack || !_isInTeam) return baseDamage;
    
    try {
      // オンラインのチームメンバー数に応じてダメージ増加
      final onlineMembers = _teamMembers.where((m) => m.isOnline).length;
      final syncBonus = 1.0 + (onlineMembers * 0.15);
      final boostedDamage = (baseDamage * syncBonus).toInt();
      
      // 同期攻撃エフェクト
      await soundManager.playCompoundEffect(CompoundEffect.comboHit);
      
      await NotificationService.showNotification(
        title: '⚡ 同期攻撃！',
        body: '$onlineMembers人の仲間と同時攻撃（${(syncBonus * 100).toInt()}%ダメージ）',
      );
      
      return boostedDamage;
      
    } catch (e) {
      print('同期攻撃エラー: $e');
      return baseDamage;
    }
  }
  
  // リアルタイム更新
  void _startRealtimeUpdates(String guildId) {
    // サポート受信のリアルタイム監視
    supabase
        .channel('team_support_$guildId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'team_supports',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: supabase.auth.currentUser?.id,
          ),
          callback: (payload) {
            receiveSupport(payload.newRecord);
          },
        )
        .subscribe();
    
    // メンバーステータスの更新監視
    supabase
        .channel('guild_members_$guildId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'guild_members',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'guild_id',
            value: guildId,
          ),
          callback: (payload) {
            _updateMemberStatus(payload.newRecord);
          },
        )
        .subscribe();
  }
  
  // メンバーステータス更新
  void _updateMemberStatus(Map<String, dynamic> data) {
    final userId = data['user_id'];
    final memberIndex = _teamMembers.indexWhere((m) => m.userId == userId);
    
    if (memberIndex != -1) {
      // メンバー情報を更新
      _teamMembers[memberIndex] = _teamMembers[memberIndex].copyWith(
        contributionPoints: data['contribution_points'] ?? 0,
      );
      notifyListeners();
    }
  }
  
  // サポートスキル解放
  void unlockSupportSkill(SupportSkillType skill) {
    switch (skill) {
      case SupportSkillType.teamHeal:
        _hasTeamHeal = true;
        break;
      case SupportSkillType.syncAttack:
        _hasSyncAttack = true;
        break;
      case SupportSkillType.emergencyShield:
        _hasEmergencyShield = true;
        break;
    }
    notifyListeners();
  }
  
  // ヘルパーメソッド
  SupportType _parseSupportType(String typeStr) {
    switch (typeStr) {
      case 'heal':
        return SupportType.heal;
      case 'shield':
        return SupportType.shield;
      case 'attackBoost':
        return SupportType.attackBoost;
      case 'defenseBoost':
        return SupportType.defenseBoost;
      default:
        return SupportType.heal;
    }
  }
  
  String _getEffectIcon(SupportType type) {
    switch (type) {
      case SupportType.heal:
        return '💚';
      case SupportType.shield:
        return '🛡️';
      case SupportType.attackBoost:
        return '⚔️';
      case SupportType.defenseBoost:
        return '🛡️';
    }
  }
  
  Future<String> _getSenderName(String senderId) async {
    try {
      final response = await supabase
          .from('users')
          .select('display_name')
          .eq('id', senderId)
          .single();
      return response['display_name'] ?? 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }
  
  // チーム退出
  void leaveTeam() {
    _teamMembers.clear();
    _currentGuildId = null;
    _isInTeam = false;
    _supportPointsReceived = 0;
    _supportPointsSent = 0;
    _hasActiveShield = false;
    _shieldExpiry = null;
    
    // チャンネルの購読解除
    supabase.removeAllChannels();
    
    notifyListeners();
  }
  
  @override
  void dispose() {
    _supportCooldownTimer?.cancel();
    super.dispose();
  }
}

// チームメンバー
class TeamMember {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int level;
  final int currentHp;
  final int maxHp;
  final int contributionPoints;
  final bool isOnline;
  
  TeamMember({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.level,
    required this.currentHp,
    required this.maxHp,
    required this.contributionPoints,
    this.isOnline = false,
  });
  
  TeamMember copyWith({
    String? userId,
    String? displayName,
    String? avatarUrl,
    int? level,
    int? currentHp,
    int? maxHp,
    int? contributionPoints,
    bool? isOnline,
  }) {
    return TeamMember(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      level: level ?? this.level,
      currentHp: currentHp ?? this.currentHp,
      maxHp: maxHp ?? this.maxHp,
      contributionPoints: contributionPoints ?? this.contributionPoints,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}

// サポートタイプ
enum SupportType {
  heal,        // 回復
  shield,      // シールド
  attackBoost, // 攻撃力UP
  defenseBoost,// 防御力UP
}

// サポートスキルタイプ
enum SupportSkillType {
  teamHeal,        // 全体回復
  syncAttack,      // 同期攻撃
  emergencyShield, // 緊急シールド
}