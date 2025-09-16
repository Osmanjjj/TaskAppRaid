import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import '../models/habit.dart';
import '../models/character.dart';
import '../models/achievement.dart';
import '../main.dart';

class OfflineService {
  static final Connectivity _connectivity = Connectivity();
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  static bool _isOnline = true;
  static final List<PendingOperation> _pendingOperations = [];
  static Timer? _syncTimer;
  
  // オフラインデータストレージキー
  static const String _habitsCacheKey = 'offline_habits';
  static const String _characterCacheKey = 'offline_character';
  static const String _achievementsCacheKey = 'offline_achievements';
  static const String _pendingOperationsKey = 'offline_pending_operations';
  static const String _lastSyncKey = 'offline_last_sync';
  
  // 初期化
  static Future<void> initialize() async {
    // 接続状態の監視開始
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );
    
    // 初期接続状態をチェック
    final result = await _connectivity.checkConnectivity();
    _isOnline = !result.contains(ConnectivityResult.none);
    
    // ペンディング操作をロード
    await _loadPendingOperations();
    
    // 定期同期タイマーの開始
    _syncTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => syncDataIfOnline(),
    );
    
    // オンラインの場合は即座に同期
    if (_isOnline) {
      await syncDataIfOnline();
    }
  }
  
  // 接続状態の変更ハンドリング
  static void _handleConnectivityChange(List<ConnectivityResult> result) {
    final wasOffline = !_isOnline;
    _isOnline = !result.contains(ConnectivityResult.none);
    
    print('Connectivity changed: ${_isOnline ? 'ONLINE' : 'OFFLINE'}');
    
    // オフラインからオンラインに復帰した場合
    if (wasOffline && _isOnline) {
      syncDataIfOnline();
    }
  }
  
  // オンライン状態の取得
  static bool get isOnline => _isOnline;
  
  // データのキャッシュ
  static Future<void> cacheData({
    List<Habit>? habits,
    Character? character,
    List<Achievement>? achievements,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    if (habits != null) {
      final habitsJson = habits.map((h) => h.toJson()).toList();
      await prefs.setString(_habitsCacheKey, jsonEncode(habitsJson));
    }
    
    if (character != null) {
      await prefs.setString(_characterCacheKey, jsonEncode(character.toJson()));
    }
    
    if (achievements != null) {
      final achievementsJson = achievements.map((a) => a.toJson()).toList();
      await prefs.setString(_achievementsCacheKey, jsonEncode(achievementsJson));
    }
    
    // 最終同期時刻を更新
    await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }
  
  // キャッシュからデータを取得
  static Future<CachedData> getCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 習慣データ
    List<Habit> habits = [];
    final habitsString = prefs.getString(_habitsCacheKey);
    if (habitsString != null) {
      final habitsList = jsonDecode(habitsString) as List;
      habits = habitsList.map((json) => Habit.fromJson(json)).toList();
    }
    
    // キャラクターデータ
    Character? character;
    final characterString = prefs.getString(_characterCacheKey);
    if (characterString != null) {
      character = Character.fromJson(jsonDecode(characterString));
    }
    
    // 実績データ
    List<Achievement> achievements = [];
    final achievementsString = prefs.getString(_achievementsCacheKey);
    if (achievementsString != null) {
      final achievementsList = jsonDecode(achievementsString) as List;
      achievements = achievementsList
          .map((json) => Achievement.fromJson(json))
          .toList();
    }
    
    // 最終同期時刻
    DateTime? lastSync;
    final lastSyncString = prefs.getString(_lastSyncKey);
    if (lastSyncString != null) {
      lastSync = DateTime.parse(lastSyncString);
    }
    
    return CachedData(
      habits: habits,
      character: character,
      achievements: achievements,
      lastSync: lastSync,
    );
  }
  
  // ペンディング操作の追加
  static Future<void> addPendingOperation(PendingOperation operation) async {
    _pendingOperations.add(operation);
    await _savePendingOperations();
  }
  
  // ペンディング操作の保存
  static Future<void> _savePendingOperations() async {
    final prefs = await SharedPreferences.getInstance();
    final operationsJson = _pendingOperations
        .map((op) => op.toJson())
        .toList();
    await prefs.setString(_pendingOperationsKey, jsonEncode(operationsJson));
  }
  
  // ペンディング操作のロード
  static Future<void> _loadPendingOperations() async {
    final prefs = await SharedPreferences.getInstance();
    final operationsString = prefs.getString(_pendingOperationsKey);
    
    if (operationsString != null) {
      final operationsList = jsonDecode(operationsString) as List;
      _pendingOperations.clear();
      _pendingOperations.addAll(
        operationsList.map((json) => PendingOperation.fromJson(json)),
      );
    }
  }
  
  // オンライン時のデータ同期
  static Future<void> syncDataIfOnline() async {
    if (!_isOnline || _pendingOperations.isEmpty) return;
    
    print('Starting data sync: ${_pendingOperations.length} operations pending');
    
    final List<PendingOperation> failedOperations = [];
    
    for (final operation in _pendingOperations) {
      try {
        await _executePendingOperation(operation);
      } catch (e) {
        print('Failed to sync operation: ${operation.type} - $e');
        failedOperations.add(operation);
      }
    }
    
    // 失敗した操作のみ保持
    _pendingOperations.clear();
    _pendingOperations.addAll(failedOperations);
    await _savePendingOperations();
    
    // サーバーから最新データを取得
    await _fetchLatestDataFromServer();
    
    print('Sync completed. Failed operations: ${failedOperations.length}');
  }
  
  // ペンディング操作の実行
  static Future<void> _executePendingOperation(PendingOperation operation) async {
    switch (operation.type) {
      case OperationType.completeHabit:
        await _syncCompleteHabit(operation);
        break;
      case OperationType.createHabit:
        await _syncCreateHabit(operation);
        break;
      case OperationType.updateHabit:
        await _syncUpdateHabit(operation);
        break;
      case OperationType.deleteHabit:
        await _syncDeleteHabit(operation);
        break;
      case OperationType.updateCharacter:
        await _syncUpdateCharacter(operation);
        break;
      case OperationType.unlockAchievement:
        await _syncUnlockAchievement(operation);
        break;
    }
  }
  
  // 習慣完了の同期
  static Future<void> _syncCompleteHabit(PendingOperation operation) async {
    final habitId = operation.data['habit_id'] as String;
    final completedAt = DateTime.parse(operation.data['completed_at'] as String);
    
    await supabase.from('habit_logs').insert({
      'habit_id': habitId,
      'user_id': supabase.auth.currentUser!.id,
      'completed_at': completedAt.toIso8601String(),
      'synced_at': DateTime.now().toIso8601String(),
    });
  }
  
  // 習慣作成の同期
  static Future<void> _syncCreateHabit(PendingOperation operation) async {
    await supabase.from('habits').insert(operation.data);
  }
  
  // 習慣更新の同期
  static Future<void> _syncUpdateHabit(PendingOperation operation) async {
    final habitId = operation.data['id'] as String;
    final updateData = Map<String, dynamic>.from(operation.data);
    updateData.remove('id');
    
    await supabase
        .from('habits')
        .update(updateData)
        .eq('id', habitId);
  }
  
  // 習慣削除の同期
  static Future<void> _syncDeleteHabit(PendingOperation operation) async {
    final habitId = operation.data['id'] as String;
    
    await supabase
        .from('habits')
        .delete()
        .eq('id', habitId);
  }
  
  // キャラクター更新の同期
  static Future<void> _syncUpdateCharacter(PendingOperation operation) async {
    final characterId = operation.data['id'] as String;
    final updateData = Map<String, dynamic>.from(operation.data);
    updateData.remove('id');
    
    await supabase
        .from('characters')
        .update(updateData)
        .eq('id', characterId);
  }
  
  // 実績解除の同期
  static Future<void> _syncUnlockAchievement(PendingOperation operation) async {
    await supabase.from('user_achievements').insert({
      'user_id': supabase.auth.currentUser!.id,
      'achievement_id': operation.data['achievement_id'],
      'unlocked_at': operation.data['unlocked_at'],
    });
  }
  
  // サーバーから最新データを取得
  static Future<void> _fetchLatestDataFromServer() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // 習慣データ取得
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId);
      
      final habits = (habitsResponse as List)
          .map((json) => Habit.fromJson(json))
          .toList();
      
      // キャラクターデータ取得
      final characterResponse = await supabase
          .from('characters')
          .select()
          .eq('user_id', userId)
          .single();
      
      final character = Character.fromJson(characterResponse);
      
      // 実績データ取得
      final achievementsResponse = await supabase
          .from('user_achievements')
          .select('*, achievements(*)')
          .eq('user_id', userId);
      
      final achievements = (achievementsResponse as List)
          .map((json) => Achievement.fromJson(json['achievements']))
          .toList();
      
      // キャッシュを更新
      await cacheData(
        habits: habits,
        character: character,
        achievements: achievements,
      );
    } catch (e) {
      print('Error fetching latest data: $e');
    }
  }
  
  // クリーンアップ
  static void dispose() {
    _connectivitySubscription?.cancel();
    _syncTimer?.cancel();
  }
  
  // キャッシュのクリア
  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_habitsCacheKey);
    await prefs.remove(_characterCacheKey);
    await prefs.remove(_achievementsCacheKey);
    await prefs.remove(_pendingOperationsKey);
    await prefs.remove(_lastSyncKey);
    _pendingOperations.clear();
  }
  
  // データの整合性チェック
  static Future<bool> validateDataIntegrity() async {
    try {
      final cachedData = await getCachedData();
      
      // 基本的な整合性チェック
      for (final habit in cachedData.habits) {
        if (habit.id.isEmpty || habit.userId.isEmpty) {
          return false;
        }
      }
      
      if (cachedData.character != null) {
        if (cachedData.character!.id.isEmpty) {
          return false;
        }
      }
      
      return true;
    } catch (e) {
      print('Data integrity check failed: $e');
      return false;
    }
  }
}

// キャッシュデータモデル
class CachedData {
  final List<Habit> habits;
  final Character? character;
  final List<Achievement> achievements;
  final DateTime? lastSync;
  
  CachedData({
    required this.habits,
    this.character,
    required this.achievements,
    this.lastSync,
  });
  
  bool get isStale {
    if (lastSync == null) return true;
    final hoursSinceSync = DateTime.now().difference(lastSync!).inHours;
    return hoursSinceSync > 24;
  }
}

// ペンディング操作モデル
class PendingOperation {
  final String id;
  final OperationType type;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  int retryCount;
  
  PendingOperation({
    required this.id,
    required this.type,
    required this.data,
    required this.createdAt,
    this.retryCount = 0,
  });
  
  factory PendingOperation.create({
    required OperationType type,
    required Map<String, dynamic> data,
  }) {
    return PendingOperation(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      data: data,
      createdAt: DateTime.now(),
    );
  }
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.toString(),
    'data': data,
    'created_at': createdAt.toIso8601String(),
    'retry_count': retryCount,
  };
  
  factory PendingOperation.fromJson(Map<String, dynamic> json) {
    return PendingOperation(
      id: json['id'],
      type: OperationType.values.firstWhere(
        (e) => e.toString() == json['type'],
      ),
      data: json['data'],
      createdAt: DateTime.parse(json['created_at']),
      retryCount: json['retry_count'] ?? 0,
    );
  }
}

// 操作タイプ
enum OperationType {
  completeHabit,
  createHabit,
  updateHabit,
  deleteHabit,
  updateCharacter,
  unlockAchievement,
}