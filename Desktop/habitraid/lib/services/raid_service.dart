import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class RaidService {
  static final _supabase = supabase;
  static StreamSubscription? _raidSubscription;
  static StreamSubscription? _participantsSubscription;
  static final _participantsController = StreamController<List<RaidParticipant>>.broadcast();
  static final _damageController = StreamController<DamageEvent>.broadcast();
  
  // リアルタイム接続の初期化
  static Future<void> initializeRealtime() async {
    await _subscribeToRaidUpdates();
    await _subscribeToParticipantUpdates();
  }
  
  // レイドバトルのリアルタイム更新を購読
  static Future<void> _subscribeToRaidUpdates() async {
    _raidSubscription?.cancel();
    
    _raidSubscription = _supabase
        .from('raid_battles')
        .stream(primaryKey: ['id'])
        .eq('status', 'active')
        .listen((data) {
          if (data.isNotEmpty) {
            final raid = RaidBattle.fromJson(data.first);
            _broadcastRaidUpdate(raid);
          }
        });
  }
  
  // 参加者のリアルタイム更新を購読
  static Future<void> _subscribeToParticipantUpdates() async {
    _participantsSubscription?.cancel();
    
    final currentRaid = await getCurrentRaid();
    if (currentRaid == null) return;
    
    _participantsSubscription = _supabase
        .from('raid_participants')
        .stream(primaryKey: ['id'])
        .eq('raid_id', currentRaid.id)
        .listen((data) {
          final participants = data.map((p) => RaidParticipant.fromJson(p)).toList();
          _participantsController.add(participants);
        });
  }
  
  // ダメージイベントをブロードキャスト
  static void _broadcastDamage(String userId, int damage, String? specialEffect) {
    _damageController.add(DamageEvent(
      userId: userId,
      damage: damage,
      specialEffect: specialEffect,
      timestamp: DateTime.now(),
    ));
  }
  
  // レイド更新をブロードキャスト
  static void _broadcastRaidUpdate(RaidBattle raid) {
    // 必要に応じて実装
  }
  
  // リアルタイム参加者ストリーム
  static Stream<List<RaidParticipant>> get participantsStream => _participantsController.stream;
  
  // リアルタイムダメージストリーム
  static Stream<DamageEvent> get damageStream => _damageController.stream;
  
  // 現在のレイドバトルを取得
  static Future<RaidBattle?> getCurrentRaid() async {
    try {
      final result = await _supabase.rpc('get_current_raid');
      
      if (result != null && result['success'] == true) {
        return RaidBattle.fromJson(result['raid']);
      }
      return null;
    } catch (e) {
      print('レイド取得エラー: $e');
      return null;
    }
  }
  
  // レイドバトルを作成（管理者用）
  static Future<String?> createRaidBattle({String? bossId}) async {
    try {
      final result = await _supabase.rpc(
        'create_raid_battle',
        params: bossId != null ? {'p_boss_id': bossId} : {},
      );
      
      return result as String?;
    } catch (e) {
      print('レイド作成エラー: $e');
      return null;
    }
  }
  
  // レイドに攻撃（リアルタイム同期付き）
  static Future<AttackResult?> attackRaid(String raidId, {int? damage}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // リアルタイムでダメージをブロードキャスト
      final actualDamage = damage ?? await _calculateDamage(userId);
      _broadcastDamage(userId, actualDamage, null);
      
      final result = await _supabase.rpc(
        'attack_raid',
        params: {
          'p_user_id': userId,
          'p_raid_id': raidId,
          'p_damage': actualDamage,
        },
      );
      
      if (result != null && result['success'] == true) {
        return AttackResult.fromJson(result);
      }
      return null;
    } catch (e) {
      print('攻撃エラー: $e');
      return null;
    }
  }
  
  // レイド参加者ランキングを取得
  static Future<List<RaidParticipant>> getRaidRanking(String raidId) async {
    try {
      final response = await _supabase
          .from('battle_participants')
          .select('''
            *,
            user:users(username, avatar_url)
          ''')
          .eq('raid_id', raidId)
          .order('damage_dealt', ascending: false)
          .limit(100);
      
      if (response == null || response is! List) return [];
      
      return response.map((data) => RaidParticipant.fromJson(data)).toList();
    } catch (e) {
      print('ランキング取得エラー: $e');
      return [];
    }
  }
  
  // レイドボス一覧を取得
  static Future<List<RaidBoss>> getRaidBosses() async {
    try {
      final response = await _supabase
          .from('raid_bosses')
          .select()
          .order('difficulty');
      
      if (response == null || response is! List) return [];
      
      return response.map((data) => RaidBoss.fromJson(data)).toList();
    } catch (e) {
      print('ボス取得エラー: $e');
      return [];
    }
  }
  
  // リアルタイムでレイドの状態を監視
  static void subscribeToRaid(String raidId, Function(RaidUpdate) onUpdate) {
    _raidSubscription?.cancel();
    
    _raidSubscription = _supabase
        .from('raid_battles:id=eq.$raidId')
        .stream(primaryKey: ['id'])
        .listen((data) {
          if (data.isNotEmpty) {
            onUpdate(RaidUpdate.fromJson(data.first));
          }
        });
  }
  
  // リアルタイムアタックログを監視
  static Stream<AttackLog> subscribeToAttackLogs(String raidId) {
    return _supabase
        .from('raid_attack_logs:raid_id=eq.$raidId')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .map((data) => data.map((log) => AttackLog.fromJson(log)).toList())
        .expand((logs) => logs);
  }
  
  // サブスクリプションを解除
  static void unsubscribe() {
    _raidSubscription?.cancel();
    _raidSubscription = null;
  }
  
  // ダメージ計算
  static Future<int> _calculateDamage(String userId) async {
    // バトルポイントに基づくダメージ計算
    try {
      final response = await _supabase
          .from('user_stats')
          .select('battle_points')
          .eq('user_id', userId)
          .single();
      
      final battlePoints = response['battle_points'] ?? 100;
      return (battlePoints * 1.5).round(); // バトルポイント × 1.5
    } catch (e) {
      return 100; // デフォルトダメージ
    }
  }
  
  // クリーンアップ
  static void dispose() {
    _raidSubscription?.cancel();
    _participantsSubscription?.cancel();
    _participantsController.close();
    _damageController.close();
  }
}

// ダメージイベント
class DamageEvent {
  final String userId;
  final int damage;
  final String? specialEffect;
  final DateTime timestamp;
  
  DamageEvent({
    required this.userId,
    required this.damage,
    this.specialEffect,
    required this.timestamp,
  });
}

// レイドバトルモデル
class RaidBattle {
  final String id;
  final String bossName;
  final int currentHp;
  final int totalHp;
  final DateTime startTime;
  final DateTime endTime;
  final int participantsCount;
  final List<dynamic> topParticipants;
  
  RaidBattle({
    required this.id,
    required this.bossName,
    required this.currentHp,
    required this.totalHp,
    required this.startTime,
    required this.endTime,
    required this.participantsCount,
    required this.topParticipants,
  });
  
  factory RaidBattle.fromJson(Map<String, dynamic> json) {
    return RaidBattle(
      id: json['id'] ?? '',
      bossName: json['boss_name'] ?? 'Unknown Boss',
      currentHp: json['current_hp'] ?? 0,
      totalHp: json['total_hp'] ?? 1,
      startTime: json['start_time'] != null 
          ? DateTime.parse(json['start_time']) 
          : DateTime.now(),
      endTime: json['end_time'] != null 
          ? DateTime.parse(json['end_time']) 
          : DateTime.now().add(const Duration(minutes: 30)),
      participantsCount: json['participants_count'] ?? 0,
      topParticipants: json['top_participants'] ?? [],
    );
  }
  
  double get hpPercentage => totalHp > 0 ? currentHp / totalHp : 0;
  bool get isActive => DateTime.now().isBefore(endTime) && currentHp > 0;
  Duration get remainingTime => endTime.difference(DateTime.now());
}

// レイドボスモデル
class RaidBoss {
  final String id;
  final String name;
  final String? description;
  final String? element;
  final int baseHp;
  final String? imageUrl;
  final String difficulty;
  final Map<String, dynamic> rewards;
  
  RaidBoss({
    required this.id,
    required this.name,
    this.description,
    this.element,
    required this.baseHp,
    this.imageUrl,
    required this.difficulty,
    required this.rewards,
  });
  
  factory RaidBoss.fromJson(Map<String, dynamic> json) {
    return RaidBoss(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown Boss',
      description: json['description'],
      element: json['element'],
      baseHp: json['base_hp'] ?? 100000,
      imageUrl: json['image_url'],
      difficulty: json['difficulty'] ?? 'normal',
      rewards: json['rewards'] ?? {},
    );
  }
  
  String get elementEmoji {
    switch (element) {
      case 'fire': return '🔥';
      case 'water': return '💧';
      case 'earth': return '🌍';
      case 'wind': return '🌪️';
      case 'light': return '✨';
      case 'dark': return '🌙';
      default: return '⚔️';
    }
  }
  
  int get difficultyColor {
    switch (difficulty) {
      case 'easy': return 0xFF4CAF50;
      case 'normal': return 0xFF2196F3;
      case 'hard': return 0xFFFF9800;
      case 'extreme': return 0xFFE91E63;
      default: return 0xFF9E9E9E;
    }
  }
}

// 攻撃結果モデル
class AttackResult {
  final bool success;
  final int damage;
  final bool critical;
  final int currentHp;
  final int totalHp;
  final bool isDefeated;
  
  AttackResult({
    required this.success,
    required this.damage,
    required this.critical,
    required this.currentHp,
    required this.totalHp,
    required this.isDefeated,
  });
  
  factory AttackResult.fromJson(Map<String, dynamic> json) {
    return AttackResult(
      success: json['success'] ?? false,
      damage: json['damage'] ?? 0,
      critical: json['critical'] ?? false,
      currentHp: json['current_hp'] ?? 0,
      totalHp: json['total_hp'] ?? 1,
      isDefeated: json['is_defeated'] ?? false,
    );
  }
}

// レイド参加者モデル
class RaidParticipant {
  final String id;
  final String userId;
  final int damageDealt;
  final int attackCount;
  final int? rank;
  final Map<String, dynamic>? user;
  
  RaidParticipant({
    required this.id,
    required this.userId,
    required this.damageDealt,
    required this.attackCount,
    this.rank,
    this.user,
  });
  
  factory RaidParticipant.fromJson(Map<String, dynamic> json) {
    return RaidParticipant(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      damageDealt: json['damage_dealt'] ?? 0,
      attackCount: json['attack_count'] ?? 0,
      rank: json['rank'],
      user: json['user'],
    );
  }
  
  String get username => user?['username'] ?? 'Unknown';
  String? get avatarUrl => user?['avatar_url'];
}

// レイド更新モデル
class RaidUpdate {
  final String id;
  final int currentHp;
  final String status;
  
  RaidUpdate({
    required this.id,
    required this.currentHp,
    required this.status,
  });
  
  factory RaidUpdate.fromJson(Map<String, dynamic> json) {
    return RaidUpdate(
      id: json['id'] ?? '',
      currentHp: json['current_hp'] ?? 0,
      status: json['status'] ?? 'active',
    );
  }
}

// アタックログモデル
class AttackLog {
  final String id;
  final String userId;
  final int damage;
  final bool critical;
  final DateTime createdAt;
  
  AttackLog({
    required this.id,
    required this.userId,
    required this.damage,
    required this.critical,
    required this.createdAt,
  });
  
  factory AttackLog.fromJson(Map<String, dynamic> json) {
    return AttackLog(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      damage: json['damage'] ?? 0,
      critical: json['critical'] ?? false,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }
}