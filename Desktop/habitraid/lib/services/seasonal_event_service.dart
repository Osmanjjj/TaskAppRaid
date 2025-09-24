import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

// 季節イベントシステム
class SeasonalEventService {
  static final _supabase = supabase;
  
  // 現在のイベントを取得
  static Future<SeasonalEvent?> getCurrentEvent() async {
    try {
      final now = DateTime.now();
      
      final response = await _supabase
          .from('seasonal_events')
          .select()
          .lte('start_date', now.toIso8601String())
          .gte('end_date', now.toIso8601String())
          .single();
      
      return SeasonalEvent.fromJson(response);
    } catch (e) {
      print('イベント取得エラー: $e');
      return null;
    }
  }
  
  // 次のイベント予定を取得
  static Future<List<SeasonalEvent>> getUpcomingEvents() async {
    try {
      final now = DateTime.now();
      
      final response = await _supabase
          .from('seasonal_events')
          .select()
          .gt('start_date', now.toIso8601String())
          .order('start_date', ascending: true)
          .limit(3);
      
      return (response as List).map((e) => SeasonalEvent.fromJson(e)).toList();
    } catch (e) {
      print('次回イベント取得エラー: $e');
      return [];
    }
  }
  
  // イベントストーリーの進行状況を取得
  static Future<EventProgress?> getEventProgress(String eventId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final response = await _supabase
          .from('event_progress')
          .select()
          .eq('event_id', eventId)
          .eq('user_id', userId)
          .single();
      
      return EventProgress.fromJson(response);
    } catch (e) {
      // 進行状況がない場合は新規作成
      return EventProgress(
        eventId: eventId,
        userId: _supabase.auth.currentUser?.id ?? '',
        currentChapter: 0,
        totalChapters: 0,
        completedQuests: [],
        unlockedRewards: [],
        storyPoints: 0,
      );
    }
  }
  
  // ストーリーチャプターを進める
  static Future<StoryResult?> progressStory({
    required String eventId,
    required int chapterNumber,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // チャプター要件の確認
      final requirements = await _checkChapterRequirements(eventId, chapterNumber);
      if (!requirements['met']) {
        return StoryResult(
          success: false,
          message: requirements['message'],
        );
      }
      
      // ストーリー進行をDBに記録
      final result = await _supabase.rpc('progress_event_story', params: {
        'p_event_id': eventId,
        'p_user_id': userId,
        'p_chapter': chapterNumber,
      });
      
      // 報酬の付与
      if (result['rewards'] != null) {
        await _grantStoryRewards(result['rewards']);
      }
      
      return StoryResult(
        success: true,
        chapter: chapterNumber,
        rewards: result['rewards'],
        nextChapterUnlocked: result['next_unlocked'],
        storyContent: result['story_content'],
      );
    } catch (e) {
      print('ストーリー進行エラー: $e');
      return null;
    }
  }
  
  // イベントクエストを取得
  static Future<List<EventQuest>> getEventQuests(String eventId) async {
    try {
      final response = await _supabase
          .from('event_quests')
          .select()
          .eq('event_id', eventId)
          .order('order_number');
      
      return (response as List).map((q) => EventQuest.fromJson(q)).toList();
    } catch (e) {
      print('イベントクエスト取得エラー: $e');
      return [];
    }
  }
  
  // イベントクエストを完了
  static Future<bool> completeEventQuest({
    required String eventId,
    required String questId,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      // クエスト完了処理
      final result = await _supabase.rpc('complete_event_quest', params: {
        'p_event_id': eventId,
        'p_quest_id': questId,
        'p_user_id': userId,
      });
      
      if (result['success']) {
        // 報酬付与
        await _grantEventRewards(result['rewards']);
        
        // ストーリーポイント加算
        await _addStoryPoints(result['story_points']);
      }
      
      return result['success'];
    } catch (e) {
      print('クエスト完了エラー: $e');
      return false;
    }
  }
  
  // イベントランキングを取得
  static Future<List<EventRanking>> getEventRanking(String eventId) async {
    try {
      final response = await _supabase
          .from('event_rankings')
          .select('''
            *,
            user:users(username, avatar_url)
          ''')
          .eq('event_id', eventId)
          .order('story_points', ascending: false)
          .limit(100);
      
      return (response as List).map((r) => EventRanking.fromJson(r)).toList();
    } catch (e) {
      print('ランキング取得エラー: $e');
      return [];
    }
  }
  
  // 季節限定ガチャを実行
  static Future<Map<String, dynamic>?> performSeasonalGacha({
    required String eventId,
    required int crystalCost,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final result = await _supabase.rpc('perform_seasonal_gacha', params: {
        'p_event_id': eventId,
        'p_user_id': userId,
        'p_crystal_cost': crystalCost,
      });
      
      return result;
    } catch (e) {
      print('季節ガチャエラー: $e');
      return null;
    }
  }
  
  // イベント限定ショップアイテムを取得
  static Future<List<EventShopItem>> getEventShopItems(String eventId) async {
    try {
      final response = await _supabase
          .from('event_shop_items')
          .select()
          .eq('event_id', eventId)
          .eq('is_available', true);
      
      return (response as List).map((i) => EventShopItem.fromJson(i)).toList();
    } catch (e) {
      print('イベントショップ取得エラー: $e');
      return [];
    }
  }
  
  // イベントショップアイテムを購入
  static Future<bool> purchaseEventItem({
    required String eventId,
    required String itemId,
    required String currency, // 'story_points' or 'crystals'
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final result = await _supabase.rpc('purchase_event_item', params: {
        'p_event_id': eventId,
        'p_item_id': itemId,
        'p_user_id': userId,
        'p_currency': currency,
      });
      
      return result['success'] ?? false;
    } catch (e) {
      print('アイテム購入エラー: $e');
      return false;
    }
  }
  
  // チャプター要件の確認
  static Future<Map<String, dynamic>> _checkChapterRequirements(
    String eventId,
    int chapterNumber,
  ) async {
    try {
      // チャプター要件を取得
      final requirements = await _supabase
          .from('event_chapters')
          .select('requirements')
          .eq('event_id', eventId)
          .eq('chapter_number', chapterNumber)
          .single();
      
      // 要件の確認
      final reqData = requirements['requirements'] ?? {};
      
      // 習慣達成要件
      if (reqData['habits_completed'] != null) {
        final completed = await _getCompletedHabitsCount();
        if (completed < reqData['habits_completed']) {
          return {
            'met': false,
            'message': '習慣を${reqData['habits_completed']}個完了する必要があります',
          };
        }
      }
      
      // ストーリーポイント要件
      if (reqData['story_points'] != null) {
        final points = await _getUserStoryPoints();
        if (points < reqData['story_points']) {
          return {
            'met': false,
            'message': 'ストーリーポイントが${reqData['story_points']}必要です',
          };
        }
      }
      
      return {'met': true};
    } catch (e) {
      return {'met': false, 'message': '要件の確認に失敗しました'};
    }
  }
  
  // ストーリー報酬の付与
  static Future<void> _grantStoryRewards(Map<String, dynamic> rewards) async {
    // 結晶の付与
    if (rewards['crystals'] != null) {
      await _grantCrystals(rewards['crystals']);
    }
    
    // 限定キャラクターの付与
    if (rewards['character'] != null) {
      await _grantCharacter(rewards['character']);
    }
    
    // 称号の付与
    if (rewards['title'] != null) {
      await _grantTitle(rewards['title']);
    }
  }
  
  // イベント報酬の付与
  static Future<void> _grantEventRewards(Map<String, dynamic> rewards) async {
    await _grantStoryRewards(rewards);
  }
  
  // ストーリーポイントの追加
  static Future<void> _addStoryPoints(int points) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      await _supabase.rpc('add_story_points', params: {
        'p_user_id': userId,
        'p_points': points,
      });
    } catch (e) {
      print('ストーリーポイント追加エラー: $e');
    }
  }
  
  // 完了した習慣数を取得
  static Future<int> _getCompletedHabitsCount() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return 0;
    
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    
    final response = await _supabase
        .from('habit_logs')
        .select()
        .eq('user_id', userId)
        .gte('completed_at', startOfDay.toIso8601String())
        .count();
    
    return response.count;
  }
  
  // ユーザーのストーリーポイントを取得
  static Future<int> _getUserStoryPoints() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return 0;
    
    final response = await _supabase
        .from('user_event_stats')
        .select('story_points')
        .eq('user_id', userId)
        .single();
    
    return response['story_points'] ?? 0;
  }
  
  // 結晶を付与
  static Future<void> _grantCrystals(Map<String, int> crystals) async {
    // Crystal Service経由で付与
    print('結晶付与: $crystals');
  }
  
  // キャラクターを付与
  static Future<void> _grantCharacter(String characterId) async {
    print('キャラクター付与: $characterId');
  }
  
  // 称号を付与
  static Future<void> _grantTitle(String titleId) async {
    print('称号付与: $titleId');
  }
}

// ========== モデルクラス ==========

class SeasonalEvent {
  final String id;
  final String name;
  final String description;
  final String theme; // 'spring', 'summer', 'autumn', 'winter', 'special'
  final DateTime startDate;
  final DateTime endDate;
  final String? bannerImageUrl;
  final Map<String, dynamic> storyContent;
  final int totalChapters;
  
  SeasonalEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.theme,
    required this.startDate,
    required this.endDate,
    this.bannerImageUrl,
    required this.storyContent,
    required this.totalChapters,
  });
  
  factory SeasonalEvent.fromJson(Map<String, dynamic> json) {
    return SeasonalEvent(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      theme: json['theme'],
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      bannerImageUrl: json['banner_image_url'],
      storyContent: json['story_content'] ?? {},
      totalChapters: json['total_chapters'] ?? 0,
    );
  }
  
  bool get isActive => DateTime.now().isAfter(startDate) && DateTime.now().isBefore(endDate);
  Duration get remainingTime => endDate.difference(DateTime.now());
}

class EventProgress {
  final String eventId;
  final String userId;
  final int currentChapter;
  final int totalChapters;
  final List<String> completedQuests;
  final List<String> unlockedRewards;
  final int storyPoints;
  
  EventProgress({
    required this.eventId,
    required this.userId,
    required this.currentChapter,
    required this.totalChapters,
    required this.completedQuests,
    required this.unlockedRewards,
    required this.storyPoints,
  });
  
  factory EventProgress.fromJson(Map<String, dynamic> json) {
    return EventProgress(
      eventId: json['event_id'],
      userId: json['user_id'],
      currentChapter: json['current_chapter'] ?? 0,
      totalChapters: json['total_chapters'] ?? 0,
      completedQuests: List<String>.from(json['completed_quests'] ?? []),
      unlockedRewards: List<String>.from(json['unlocked_rewards'] ?? []),
      storyPoints: json['story_points'] ?? 0,
    );
  }
  
  double get progressPercentage => totalChapters > 0 ? currentChapter / totalChapters : 0;
}

class StoryResult {
  final bool success;
  final String? message;
  final int? chapter;
  final Map<String, dynamic>? rewards;
  final bool? nextChapterUnlocked;
  final Map<String, dynamic>? storyContent;
  
  StoryResult({
    required this.success,
    this.message,
    this.chapter,
    this.rewards,
    this.nextChapterUnlocked,
    this.storyContent,
  });
}

class EventQuest {
  final String id;
  final String eventId;
  final String name;
  final String description;
  final Map<String, dynamic> objectives;
  final Map<String, dynamic> rewards;
  final int storyPoints;
  final int orderNumber;
  
  EventQuest({
    required this.id,
    required this.eventId,
    required this.name,
    required this.description,
    required this.objectives,
    required this.rewards,
    required this.storyPoints,
    required this.orderNumber,
  });
  
  factory EventQuest.fromJson(Map<String, dynamic> json) {
    return EventQuest(
      id: json['id'],
      eventId: json['event_id'],
      name: json['name'],
      description: json['description'],
      objectives: json['objectives'] ?? {},
      rewards: json['rewards'] ?? {},
      storyPoints: json['story_points'] ?? 0,
      orderNumber: json['order_number'] ?? 0,
    );
  }
}

class EventRanking {
  final int rank;
  final String userId;
  final String username;
  final String? avatarUrl;
  final int storyPoints;
  final int completedQuests;
  final int currentChapter;
  
  EventRanking({
    required this.rank,
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.storyPoints,
    required this.completedQuests,
    required this.currentChapter,
  });
  
  factory EventRanking.fromJson(Map<String, dynamic> json) {
    return EventRanking(
      rank: json['rank'] ?? 0,
      userId: json['user_id'],
      username: json['user']['username'] ?? 'Unknown',
      avatarUrl: json['user']['avatar_url'],
      storyPoints: json['story_points'] ?? 0,
      completedQuests: json['completed_quests'] ?? 0,
      currentChapter: json['current_chapter'] ?? 0,
    );
  }
}

class EventShopItem {
  final String id;
  final String eventId;
  final String name;
  final String description;
  final String itemType; // 'character', 'skin', 'crystal', 'boost'
  final int price;
  final String currency; // 'story_points', 'crystals'
  final int? stock;
  final bool isLimited;
  
  EventShopItem({
    required this.id,
    required this.eventId,
    required this.name,
    required this.description,
    required this.itemType,
    required this.price,
    required this.currency,
    this.stock,
    required this.isLimited,
  });
  
  factory EventShopItem.fromJson(Map<String, dynamic> json) {
    return EventShopItem(
      id: json['id'],
      eventId: json['event_id'],
      name: json['name'],
      description: json['description'],
      itemType: json['item_type'],
      price: json['price'] ?? 0,
      currency: json['currency'],
      stock: json['stock'],
      isLimited: json['is_limited'] ?? false,
    );
  }
}