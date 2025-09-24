import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

// 位置情報イベントサービス
class LocationEventService {
  static final _supabase = supabase;
  
  // 位置情報の権限を確認・リクエスト
  static Future<bool> requestLocationPermission() async {
    try {
      // 位置情報サービスが有効か確認
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('位置情報サービスが無効です');
        return false;
      }
      
      // 権限を確認
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('位置情報の権限が拒否されました');
          return false;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        print('位置情報の権限が永続的に拒否されています');
        return false;
      }
      
      return true;
    } catch (e) {
      print('位置情報権限エラー: $e');
      return false;
    }
  }
  
  // 現在地を取得
  static Future<Position?> getCurrentLocation() async {
    try {
      if (!await requestLocationPermission()) {
        return null;
      }
      
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('現在地取得エラー: $e');
      return null;
    }
  }
  
  // 近くの聖地を検索
  static Future<List<SacredPlace>> findNearbySacredPlaces({
    double radiusKm = 5.0,
  }) async {
    try {
      final position = await getCurrentLocation();
      if (position == null) return [];
      
      // 近くの聖地を検索
      final response = await _supabase.rpc('find_nearby_sacred_places', params: {
        'user_lat': position.latitude,
        'user_lng': position.longitude,
        'radius_km': radiusKm,
      });
      
      return (response as List).map((p) => SacredPlace.fromJson(p)).toList();
    } catch (e) {
      print('聖地検索エラー: $e');
      return [];
    }
  }
  
  // 聖地にチェックイン
  static Future<CheckInResult?> checkInSacredPlace(String placeId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final position = await getCurrentLocation();
      if (position == null) {
        return CheckInResult(
          success: false,
          message: '現在地を取得できません',
        );
      }
      
      // 聖地との距離を確認
      final distance = await _calculateDistanceToPlace(placeId, position);
      if (distance > 0.1) { // 100m以内でチェックイン可能
        return CheckInResult(
          success: false,
          message: '聖地から${(distance * 1000).round()}m離れています。もっと近づいてください',
        );
      }
      
      // チェックイン処理
      final result = await _supabase.rpc('check_in_sacred_place', params: {
        'p_user_id': userId,
        'p_place_id': placeId,
        'p_lat': position.latitude,
        'p_lng': position.longitude,
      });
      
      if (result['success']) {
        return CheckInResult(
          success: true,
          message: 'チェックイン成功！',
          rewards: result['rewards'],
          newAchievement: result['achievement'],
        );
      }
      
      return CheckInResult(
        success: false,
        message: result['message'] ?? 'チェックインに失敗しました',
      );
    } catch (e) {
      print('チェックインエラー: $e');
      return null;
    }
  }
  
  // 領域戦（エリアバトル）に参加
  static Future<AreaBattleResult?> joinAreaBattle() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final position = await getCurrentLocation();
      if (position == null) return null;
      
      // 現在のエリアを取得
      final area = await _getCurrentArea(position);
      if (area == null) {
        return AreaBattleResult(
          success: false,
          message: 'バトルエリア外です',
        );
      }
      
      // エリアバトルに参加
      final result = await _supabase.rpc('join_area_battle', params: {
        'p_user_id': userId,
        'p_area_id': area.id,
        'p_lat': position.latitude,
        'p_lng': position.longitude,
      });
      
      return AreaBattleResult(
        success: result['success'],
        areaId: area.id,
        areaName: area.name,
        currentTeam: result['team'],
        contribution: result['contribution'],
        areaStatus: result['area_status'],
      );
    } catch (e) {
      print('エリアバトル参加エラー: $e');
      return null;
    }
  }
  
  // AR習慣スポットを作成
  static Future<bool> createARHabitSpot({
    required String habitId,
    required String message,
    String? imageUrl,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final position = await getCurrentLocation();
      if (position == null) return false;
      
      // ARスポットを作成
      await _supabase.from('ar_habit_spots').insert({
        'creator_id': userId,
        'habit_id': habitId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'message': message,
        'image_url': imageUrl,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // 作成報酬
      await _grantSpotCreationReward();
      
      return true;
    } catch (e) {
      print('ARスポット作成エラー: $e');
      return false;
    }
  }
  
  // 近くのARスポットを発見
  static Future<List<ARHabitSpot>> discoverNearbyARSpots({
    double radiusKm = 1.0,
  }) async {
    try {
      final position = await getCurrentLocation();
      if (position == null) return [];
      
      final response = await _supabase.rpc('find_nearby_ar_spots', params: {
        'user_lat': position.latitude,
        'user_lng': position.longitude,
        'radius_km': radiusKm,
      });
      
      return (response as List).map((s) => ARHabitSpot.fromJson(s)).toList();
    } catch (e) {
      print('ARスポット検索エラー: $e');
      return [];
    }
  }
  
  // 歩数と移動距離に基づくイベント
  static Future<WalkingEventResult?> checkWalkingEvent() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      // 今日の移動データを取得
      final walkData = await _getTodayWalkingData();
      
      // イベント条件をチェック
      final events = <String>[];
      final rewards = <String, dynamic>{};
      
      // 1万歩達成
      if (walkData['steps'] >= 10000) {
        events.add('万歩計マスター');
        rewards['crystals'] = {'blue': 10, 'green': 2};
      }
      
      // 5km移動
      if (walkData['distance'] >= 5.0) {
        events.add('長距離ウォーカー');
        rewards['battle_points'] = 100;
      }
      
      // 新しいエリア発見
      if (walkData['new_areas'] > 0) {
        events.add('探検家');
        rewards['crystals'] = {'rainbow': 1};
      }
      
      if (events.isEmpty) return null;
      
      // 報酬を付与
      await _grantWalkingRewards(rewards);
      
      return WalkingEventResult(
        events: events,
        rewards: rewards,
        totalSteps: walkData['steps'],
        totalDistance: walkData['distance'],
        newAreasDiscovered: walkData['new_areas'],
      );
    } catch (e) {
      print('歩行イベントチェックエラー: $e');
      return null;
    }
  }
  
  // リアルワールドクエスト
  static Future<List<RealWorldQuest>> getRealWorldQuests() async {
    try {
      final position = await getCurrentLocation();
      if (position == null) return [];
      
      // 位置に基づくクエストを取得
      final response = await _supabase.rpc('get_real_world_quests', params: {
        'user_lat': position.latitude,
        'user_lng': position.longitude,
      });
      
      return (response as List).map((q) => RealWorldQuest.fromJson(q)).toList();
    } catch (e) {
      print('リアルワールドクエスト取得エラー: $e');
      return [];
    }
  }
  
  // 週末限定：地域レイドボス
  static Future<RegionalRaidBoss?> getRegionalRaidBoss() async {
    try {
      final position = await getCurrentLocation();
      if (position == null) return null;
      
      // 現在の地域を取得
      final region = await _getCurrentRegion(position);
      if (region == null) return null;
      
      // 地域レイドボスを取得
      final response = await _supabase
          .from('regional_raid_bosses')
          .select()
          .eq('region_id', region.id)
          .eq('is_active', true)
          .single();
      
      return RegionalRaidBoss.fromJson(response);
    } catch (e) {
      print('地域レイドボス取得エラー: $e');
      return null;
    }
  }
  
  // ========== ヘルパー関数 ==========
  
  // 聖地との距離を計算（km）
  static Future<double> _calculateDistanceToPlace(String placeId, Position position) async {
    final place = await _supabase
        .from('sacred_places')
        .select('latitude, longitude')
        .eq('id', placeId)
        .single();
    
    return Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      place['latitude'],
      place['longitude'],
    ) / 1000; // メートルからキロメートルに変換
  }
  
  // 現在のエリアを取得
  static Future<BattleArea?> _getCurrentArea(Position position) async {
    try {
      final response = await _supabase.rpc('get_current_area', params: {
        'lat': position.latitude,
        'lng': position.longitude,
      });
      
      if (response != null) {
        return BattleArea.fromJson(response);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  // 現在の地域を取得
  static Future<Region?> _getCurrentRegion(Position position) async {
    try {
      final response = await _supabase.rpc('get_current_region', params: {
        'lat': position.latitude,
        'lng': position.longitude,
      });
      
      if (response != null) {
        return Region.fromJson(response);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  
  // 今日の歩行データを取得
  static Future<Map<String, dynamic>> _getTodayWalkingData() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return {'steps': 0, 'distance': 0.0, 'new_areas': 0};
    
    final response = await _supabase
        .from('daily_walking_stats')
        .select()
        .eq('user_id', userId)
        .eq('date', DateTime.now().toIso8601String().split('T')[0])
        .single();
    
    return {
      'steps': response['steps'] ?? 0,
      'distance': response['distance_km'] ?? 0.0,
      'new_areas': response['new_areas_discovered'] ?? 0,
    };
  }
  
  // スポット作成報酬
  static Future<void> _grantSpotCreationReward() async {
    // 虹結晶を付与
    print('ARスポット作成報酬: 虹結晶×1');
  }
  
  // 歩行報酬を付与
  static Future<void> _grantWalkingRewards(Map<String, dynamic> rewards) async {
    print('歩行報酬付与: $rewards');
  }
}

// ========== モデルクラス ==========

class SacredPlace {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final String? imageUrl;
  final int visitCount;
  final Map<String, dynamic> rewards;
  
  SacredPlace({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.imageUrl,
    required this.visitCount,
    required this.rewards,
  });
  
  factory SacredPlace.fromJson(Map<String, dynamic> json) {
    return SacredPlace(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      imageUrl: json['image_url'],
      visitCount: json['visit_count'] ?? 0,
      rewards: json['rewards'] ?? {},
    );
  }
}

class CheckInResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? rewards;
  final String? newAchievement;
  
  CheckInResult({
    required this.success,
    required this.message,
    this.rewards,
    this.newAchievement,
  });
}

class BattleArea {
  final String id;
  final String name;
  final String controllingTeam;
  final int controlPercentage;
  
  BattleArea({
    required this.id,
    required this.name,
    required this.controllingTeam,
    required this.controlPercentage,
  });
  
  factory BattleArea.fromJson(Map<String, dynamic> json) {
    return BattleArea(
      id: json['id'],
      name: json['name'],
      controllingTeam: json['controlling_team'] ?? 'neutral',
      controlPercentage: json['control_percentage'] ?? 0,
    );
  }
}

class AreaBattleResult {
  final bool success;
  final String? message;
  final String? areaId;
  final String? areaName;
  final String? currentTeam;
  final int? contribution;
  final Map<String, dynamic>? areaStatus;
  
  AreaBattleResult({
    required this.success,
    this.message,
    this.areaId,
    this.areaName,
    this.currentTeam,
    this.contribution,
    this.areaStatus,
  });
}

class ARHabitSpot {
  final String id;
  final String creatorId;
  final String habitId;
  final double latitude;
  final double longitude;
  final String message;
  final String? imageUrl;
  final int likeCount;
  final DateTime createdAt;
  
  ARHabitSpot({
    required this.id,
    required this.creatorId,
    required this.habitId,
    required this.latitude,
    required this.longitude,
    required this.message,
    this.imageUrl,
    required this.likeCount,
    required this.createdAt,
  });
  
  factory ARHabitSpot.fromJson(Map<String, dynamic> json) {
    return ARHabitSpot(
      id: json['id'],
      creatorId: json['creator_id'],
      habitId: json['habit_id'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      message: json['message'],
      imageUrl: json['image_url'],
      likeCount: json['like_count'] ?? 0,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class WalkingEventResult {
  final List<String> events;
  final Map<String, dynamic> rewards;
  final int totalSteps;
  final double totalDistance;
  final int newAreasDiscovered;
  
  WalkingEventResult({
    required this.events,
    required this.rewards,
    required this.totalSteps,
    required this.totalDistance,
    required this.newAreasDiscovered,
  });
}

class RealWorldQuest {
  final String id;
  final String name;
  final String description;
  final String questType; // 'location', 'walking', 'ar'
  final Map<String, dynamic> objectives;
  final Map<String, dynamic> rewards;
  final DateTime? deadline;
  
  RealWorldQuest({
    required this.id,
    required this.name,
    required this.description,
    required this.questType,
    required this.objectives,
    required this.rewards,
    this.deadline,
  });
  
  factory RealWorldQuest.fromJson(Map<String, dynamic> json) {
    return RealWorldQuest(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      questType: json['quest_type'],
      objectives: json['objectives'] ?? {},
      rewards: json['rewards'] ?? {},
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
    );
  }
}

class RegionalRaidBoss {
  final String id;
  final String regionId;
  final String name;
  final String description;
  final int totalHp;
  final int currentHp;
  final DateTime startTime;
  final DateTime endTime;
  final Map<String, dynamic> rewards;
  
  RegionalRaidBoss({
    required this.id,
    required this.regionId,
    required this.name,
    required this.description,
    required this.totalHp,
    required this.currentHp,
    required this.startTime,
    required this.endTime,
    required this.rewards,
  });
  
  factory RegionalRaidBoss.fromJson(Map<String, dynamic> json) {
    return RegionalRaidBoss(
      id: json['id'],
      regionId: json['region_id'],
      name: json['name'],
      description: json['description'],
      totalHp: json['total_hp'] ?? 1000000,
      currentHp: json['current_hp'] ?? 1000000,
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      rewards: json['rewards'] ?? {},
    );
  }
}

class Region {
  final String id;
  final String name;
  
  Region({required this.id, required this.name});
  
  factory Region.fromJson(Map<String, dynamic> json) {
    return Region(
      id: json['id'],
      name: json['name'],
    );
  }
}