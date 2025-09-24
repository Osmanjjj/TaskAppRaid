import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';

/// 🤖 AIコーチ連携サービス
/// 習慣達成が困難な時にAIがアドバイス、キャラクターがAI人格を持つ
class AICoachService {
  static final _supabase = supabase;
  static Timer? _analyticTimer;
  
  // AIコーチレベル
  static const Map<String, AICoachLevel> coachLevels = {
    'basic': AICoachLevel('basic', 'ベーシックコーチ', 0, false),
    'advanced': AICoachLevel('advanced', 'アドバンスコーチ', 500, true),
    'expert': AICoachLevel('expert', 'エキスパートコーチ', 1000, true),
    'master': AICoachLevel('master', 'マスターコーチ', 2000, true),
  };
  
  // キャラクター人格タイプ
  static const Map<String, PersonalityType> personalities = {
    'motivator': PersonalityType(
      'motivator',
      'モチベーター',
      '励ましと応援に特化',
      ['情熱的', 'ポジティブ', 'エネルギッシュ'],
    ),
    'strategist': PersonalityType(
      'strategist',
      'ストラテジスト',
      '計画と戦略に特化',
      ['論理的', '分析的', '計画的'],
    ),
    'companion': PersonalityType(
      'companion',
      'コンパニオン',
      '共感と寄り添いに特化',
      ['優しい', '共感的', '支援的'],
    ),
    'challenger': PersonalityType(
      'challenger',
      'チャレンジャー',
      '挑戦と成長に特化',
      ['挑戦的', '成長志向', '競争的'],
    ),
    'sage': PersonalityType(
      'sage',
      'セージ',
      '知恵と洞察に特化',
      ['賢明', '洞察力', '哲学的'],
    ),
  };
  
  /// AIコーチセッションを開始
  static Future<Map<String, dynamic>> startCoachingSession({
    required String habitId,
    required String issue, // motivation, difficulty, time_management, consistency
    Map<String, dynamic>? context,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ユーザーのコーチレベルを取得
      final userCoach = await _getUserCoachLevel(userId);
      
      // 習慣データを取得
      final habit = await _supabase
          .from('habits')
          .select()
          .eq('id', habitId)
          .single();
      
      // ユーザーの習慣履歴を分析
      final analysis = await _analyzeUserBehavior(userId, habitId);
      
      // AI応答を生成
      final advice = await _generateAIAdvice(
        issue: issue,
        habit: habit,
        analysis: analysis,
        context: context,
        coachLevel: userCoach['level'],
      );
      
      // セッションを記録
      await _recordCoachingSession(
        userId: userId,
        habitId: habitId,
        issue: issue,
        advice: advice,
        coachLevel: userCoach['level'],
      );
      
      // キャラクターの人格応答も生成
      final characterResponse = await _generateCharacterResponse(
        userId: userId,
        advice: advice,
      );
      
      return {
        'success': true,
        'sessionId': DateTime.now().millisecondsSinceEpoch.toString(),
        'advice': advice,
        'characterResponse': characterResponse,
        'actionPlan': advice['actionPlan'],
        'motivationalQuote': advice['quote'],
        'nextCheckIn': DateTime.now().add(Duration(days: 1)),
      };
    } catch (e) {
      print('コーチングセッション開始エラー: $e');
      throw e;
    }
  }
  
  /// キャラクターにAI人格を設定
  static Future<Map<String, dynamic>> setCharacterPersonality({
    required String characterId,
    required String personalityType,
    Map<String, dynamic>? customTraits,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // キャラクターの所有権を確認
      final character = await _supabase
          .from('characters')
          .select()
          .eq('id', characterId)
          .eq('user_id', userId)
          .single();
      
      if (character == null) {
        throw Exception('キャラクターが見つかりません');
      }
      
      // 人格タイプを取得
      final personality = personalities[personalityType];
      if (personality == null) {
        throw Exception('無効な人格タイプです');
      }
      
      // AI人格データを作成
      final personalityData = {
        'character_id': characterId,
        'personality_type': personalityType,
        'personality_name': personality.displayName,
        'traits': personality.traits,
        'custom_traits': customTraits,
        'dialogue_style': _getDialogueStyle(personalityType),
        'response_patterns': _getResponsePatterns(personalityType),
        'memory': {}, // キャラクターの記憶
        'relationship_level': 1,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      // 既存の人格を更新または新規作成
      await _supabase.from('character_personalities').upsert(
        personalityData,
        onConflict: 'character_id',
      );
      
      // キャラクターの初期挨拶を生成
      final greeting = _generatePersonalityGreeting(personality, character['name']);
      
      return {
        'success': true,
        'characterId': characterId,
        'personalityType': personalityType,
        'personalityName': personality.displayName,
        'traits': personality.traits,
        'greeting': greeting,
        'message': 'キャラクターに人格が設定されました！',
      };
    } catch (e) {
      print('キャラクター人格設定エラー: $e');
      throw e;
    }
  }
  
  /// 高度なAIコーチを解放（課金機能）
  static Future<Map<String, dynamic>> unlockAdvancedCoach({
    required String level, // advanced, expert, master
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      final coachLevel = coachLevels[level];
      if (coachLevel == null || !coachLevel.isPremium) {
        throw Exception('無効なコーチレベルです');
      }
      
      // コーチレベルをアンロック
      await _supabase.from('user_ai_coaches').upsert({
        'user_id': userId,
        'coach_level': level,
        'unlocked_at': DateTime.now().toIso8601String(),
        'features': _getCoachFeatures(level),
        'monthly_sessions': _getMonthlySessionLimit(level),
        'remaining_sessions': _getMonthlySessionLimit(level),
      }, onConflict: 'user_id');
      
      // 特別な機能を付与
      final features = await _unlockCoachFeatures(userId, level);
      
      return {
        'success': true,
        'coachLevel': level,
        'displayName': coachLevel.displayName,
        'features': features,
        'monthlySessionLimit': _getMonthlySessionLimit(level),
        'message': '${coachLevel.displayName}が解放されました！',
      };
    } catch (e) {
      print('AIコーチ解放エラー: $e');
      throw e;
    }
  }
  
  /// 習慣達成の予測分析
  static Future<Map<String, dynamic>> predictHabitSuccess({
    required String habitId,
    int daysAhead = 7,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // 過去の習慣データを取得
      final history = await _supabase
          .from('habit_logs')
          .select()
          .eq('habit_id', habitId)
          .eq('user_id', userId)
          .order('completed_at', ascending: false)
          .limit(30);
      
      // パターン分析
      final patterns = _analyzePatterns(history);
      
      // 成功確率を計算
      final successProbability = _calculateSuccessProbability(patterns);
      
      // リスク要因を特定
      final riskFactors = _identifyRiskFactors(patterns);
      
      // 改善提案を生成
      final improvements = _generateImprovements(riskFactors);
      
      // 予測グラフデータを作成
      final predictionData = _generatePredictionGraph(
        patterns,
        daysAhead,
        successProbability,
      );
      
      return {
        'habitId': habitId,
        'successProbability': successProbability,
        'riskFactors': riskFactors,
        'improvements': improvements,
        'predictionGraph': predictionData,
        'confidence': _calculateConfidence(history.length),
        'analysisDate': DateTime.now(),
      };
    } catch (e) {
      print('習慣成功予測エラー: $e');
      throw e;
    }
  }
  
  /// AIによる習慣最適化提案
  static Future<Map<String, dynamic>> optimizeHabitSchedule() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // すべての習慣を取得
      final habits = await _supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .eq('is_archived', false);
      
      // 習慣履歴を分析
      final completionData = await _getCompletionData(userId);
      
      // 最適な時間帯を計算
      final optimalTimes = _calculateOptimalTimes(habits, completionData);
      
      // 優先順位を提案
      final priorities = _suggestPriorities(habits, completionData);
      
      // 習慣のグループ化を提案
      final groupings = _suggestGroupings(habits);
      
      // 改善スケジュールを生成
      final optimizedSchedule = _generateOptimizedSchedule(
        habits,
        optimalTimes,
        priorities,
        groupings,
      );
      
      return {
        'success': true,
        'optimizedSchedule': optimizedSchedule,
        'optimalTimes': optimalTimes,
        'priorities': priorities,
        'groupings': groupings,
        'expectedImprovement': '完了率が平均23%向上する見込みです',
        'message': '習慣スケジュールの最適化案を作成しました',
      };
    } catch (e) {
      print('習慣最適化エラー: $e');
      throw e;
    }
  }
  
  /// チャットボット応答
  static Future<Map<String, dynamic>> chatWithAICoach({
    required String message,
    String? sessionId,
    Map<String, dynamic>? context,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');
      
      // ユーザーのコーチレベルを確認
      final coachLevel = await _getUserCoachLevel(userId);
      
      // セッション履歴を取得
      List<Map<String, dynamic>> history = [];
      if (sessionId != null) {
        history = await _getChatHistory(sessionId);
      }
      
      // インテント分析
      final intent = _analyzeIntent(message);
      
      // コンテキスト理解
      final enhancedContext = _buildContext(userId, intent, context, history);
      
      // AI応答を生成
      final response = await _generateChatResponse(
        message: message,
        intent: intent,
        context: enhancedContext,
        history: history,
        coachLevel: coachLevel['level'],
      );
      
      // チャット履歴を保存
      await _saveChatHistory(
        userId: userId,
        sessionId: sessionId ?? DateTime.now().millisecondsSinceEpoch.toString(),
        message: message,
        response: response,
      );
      
      // キャラクターも反応
      final characterReaction = await _getCharacterReaction(userId, response['emotion']);
      
      return {
        'success': true,
        'response': response['message'],
        'suggestions': response['suggestions'],
        'emotion': response['emotion'],
        'characterReaction': characterReaction,
        'actionItems': response['actionItems'],
        'sessionId': sessionId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      };
    } catch (e) {
      print('AIチャットエラー: $e');
      throw e;
    }
  }
  
  // === プライベートメソッド ===
  
  static Future<Map<String, dynamic>> _getUserCoachLevel(String userId) async {
    final coach = await _supabase
        .from('user_ai_coaches')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    
    if (coach == null) {
      return {'level': 'basic', 'features': []};
    }
    
    return {
      'level': coach['coach_level'],
      'features': coach['features'] ?? [],
      'remainingSessions': coach['remaining_sessions'] ?? 0,
    };
  }
  
  static Future<Map<String, dynamic>> _analyzeUserBehavior(
    String userId,
    String habitId,
  ) async {
    // 過去30日間の習慣データを分析
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));
    
    final logs = await _supabase
        .from('habit_logs')
        .select()
        .eq('user_id', userId)
        .eq('habit_id', habitId)
        .gte('completed_at', thirtyDaysAgo.toIso8601String());
    
    // 完了率
    final completionRate = logs.length / 30.0;
    
    // 最も成功する時間帯
    Map<int, int> hourDistribution = {};
    for (var log in logs) {
      final hour = DateTime.parse(log['completed_at']).hour;
      hourDistribution[hour] = (hourDistribution[hour] ?? 0) + 1;
    }
    
    int? bestHour;
    int maxCount = 0;
    hourDistribution.forEach((hour, count) {
      if (count > maxCount) {
        maxCount = count;
        bestHour = hour;
      }
    });
    
    // ストリーク分析
    int currentStreak = 0;
    int maxStreak = 0;
    // ストリーク計算ロジック...
    
    return {
      'completionRate': completionRate,
      'bestHour': bestHour,
      'currentStreak': currentStreak,
      'maxStreak': maxStreak,
      'totalCompletions': logs.length,
    };
  }
  
  static Future<Map<String, dynamic>> _generateAIAdvice({
    required String issue,
    required Map<String, dynamic> habit,
    required Map<String, dynamic> analysis,
    Map<String, dynamic>? context,
    required String coachLevel,
  }) async {
    // AIアドバイス生成ロジック（実際にはOpenAI APIなどを使用）
    Map<String, dynamic> advice = {
      'mainAdvice': '',
      'actionPlan': [],
      'quote': '',
    };
    
    switch (issue) {
      case 'motivation':
        advice['mainAdvice'] = '完了率${(analysis['completionRate'] * 100).round()}%は素晴らしい進歩です！';
        advice['actionPlan'] = [
          '小さな目標から始める',
          '達成したら自分へのご褒美を設定',
          '進捗を可視化する',
        ];
        advice['quote'] = '千里の道も一歩から';
        break;
      
      case 'difficulty':
        advice['mainAdvice'] = 'この習慣を簡単にする方法を見つけましょう';
        advice['actionPlan'] = [
          '習慣を小さく分割する',
          '環境を整える',
          '代替案を用意する',
        ];
        advice['quote'] = '困難は分割せよ';
        break;
      
      case 'time_management':
        final bestHour = analysis['bestHour'] ?? 9;
        advice['mainAdvice'] = 'あなたは${bestHour}時頃が最も成功しやすいようです';
        advice['actionPlan'] = [
          '${bestHour}時にリマインダーを設定',
          '前後の活動とリンクさせる',
          '時間をブロックする',
        ];
        advice['quote'] = '時間は最も貴重な資源';
        break;
      
      case 'consistency':
        advice['mainAdvice'] = '一貫性を保つための戦略を立てましょう';
        advice['actionPlan'] = [
          'トリガーを設定する',
          '習慣スタッキングを活用',
          '進捗トラッカーを使用',
        ];
        advice['quote'] = '継続は力なり';
        break;
    }
    
    // 高度なコーチレベルの場合、より詳細なアドバイスを追加
    if (coachLevel != 'basic') {
      advice['deepAnalysis'] = _generateDeepAnalysis(issue, analysis);
      advice['scientificBasis'] = _getScientificBasis(issue);
      advice['personalizedTips'] = _getPersonalizedTips(analysis);
    }
    
    return advice;
  }
  
  static Map<String, dynamic> _generateDeepAnalysis(
    String issue,
    Map<String, dynamic> analysis,
  ) {
    return {
      'patterns': '過去のデータから特定のパターンを検出しました',
      'blockers': '主な障壁となっている要因',
      'opportunities': '改善の機会',
    };
  }
  
  static String _getScientificBasis(String issue) {
    switch (issue) {
      case 'motivation':
        return '自己決定理論によると、自律性・有能感・関係性が動機付けの鍵です';
      case 'difficulty':
        return '行動経済学の「ナッジ理論」を活用して習慣を簡単にしましょう';
      case 'time_management':
        return 'サーカディアンリズムに基づいた最適なタイミング';
      case 'consistency':
        return '習慣ループ（きっかけ→ルーティン→報酬）の強化';
      default:
        return '';
    }
  }
  
  static List<String> _getPersonalizedTips(Map<String, dynamic> analysis) {
    List<String> tips = [];
    
    if (analysis['completionRate'] < 0.5) {
      tips.add('目標を50%小さくすることから始めましょう');
    }
    
    if (analysis['currentStreak'] == 0) {
      tips.add('今日から新しいストリークを始めるチャンス！');
    }
    
    if (analysis['bestHour'] != null) {
      tips.add('${analysis['bestHour']}時は「ゴールデンタイム」です');
    }
    
    return tips;
  }
  
  static Future<Map<String, dynamic>> _generateCharacterResponse(
    String userId,
    Map<String, dynamic> advice,
  ) async {
    // キャラクターの人格を取得
    final character = await _supabase
        .from('characters')
        .select('*, character_personalities(*)')
        .eq('user_id', userId)
        .eq('is_active', true)
        .maybeSingle();
    
    if (character == null || character['character_personalities'] == null) {
      return {
        'message': '頑張って！',
        'emotion': 'supportive',
      };
    }
    
    final personality = character['character_personalities'][0];
    final personalityType = personality['personality_type'];
    
    // 人格タイプに基づいた応答を生成
    String message = '';
    String emotion = '';
    
    switch (personalityType) {
      case 'motivator':
        message = 'きみならできる！僕が信じてるから大丈夫！🔥';
        emotion = 'excited';
        break;
      case 'strategist':
        message = 'このプランに従えば、成功確率は87%上昇します。';
        emotion = 'analytical';
        break;
      case 'companion':
        message = '一緒に頑張ろうね。いつもそばにいるよ。';
        emotion = 'caring';
        break;
      case 'challenger':
        message = 'この程度で満足？もっと高みを目指そうぜ！';
        emotion = 'challenging';
        break;
      case 'sage':
        message = '成長への道は一歩一歩。焦らず進もう。';
        emotion = 'wise';
        break;
    }
    
    return {
      'message': message,
      'emotion': emotion,
      'characterName': character['name'],
    };
  }
  
  static Future<void> _recordCoachingSession({
    required String userId,
    required String habitId,
    required String issue,
    required Map<String, dynamic> advice,
    required String coachLevel,
  }) async {
    await _supabase.from('ai_coaching_sessions').insert({
      'user_id': userId,
      'habit_id': habitId,
      'issue_type': issue,
      'advice_given': advice,
      'coach_level': coachLevel,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static Map<String, dynamic> _getDialogueStyle(String personalityType) {
    switch (personalityType) {
      case 'motivator':
        return {'tone': 'enthusiastic', 'formality': 'casual', 'emoji': true};
      case 'strategist':
        return {'tone': 'professional', 'formality': 'formal', 'emoji': false};
      case 'companion':
        return {'tone': 'warm', 'formality': 'friendly', 'emoji': true};
      case 'challenger':
        return {'tone': 'bold', 'formality': 'direct', 'emoji': false};
      case 'sage':
        return {'tone': 'calm', 'formality': 'respectful', 'emoji': false};
      default:
        return {'tone': 'neutral', 'formality': 'balanced', 'emoji': false};
    }
  }
  
  static List<String> _getResponsePatterns(String personalityType) {
    switch (personalityType) {
      case 'motivator':
        return ['すごい！', 'きみならできる！', '最高だね！'];
      case 'strategist':
        return ['分析によると', 'データが示すのは', '効率的な方法は'];
      case 'companion':
        return ['一緒に頑張ろう', '大丈夫だよ', 'いつも応援してる'];
      case 'challenger':
        return ['もっとできるはず', 'この程度？', '限界を超えろ'];
      case 'sage':
        return ['経験が教えるのは', '長い目で見れば', '本質を見極めよう'];
      default:
        return ['頑張って', 'いいね', '続けよう'];
    }
  }
  
  static String _generatePersonalityGreeting(
    PersonalityType personality,
    String characterName,
  ) {
    switch (personality.id) {
      case 'motivator':
        return 'やっほー！$characterNameだよ！今日も一緒に最高の一日にしよう！🌟';
      case 'strategist':
        return 'こんにちは。$characterNameです。効率的な習慣形成をサポートします。';
      case 'companion':
        return 'こんにちは♪ $characterNameです。いつもあなたのそばにいるよ。';
      case 'challenger':
        return '$characterNameだ。俺と一緒に限界を超えてみないか？';
      case 'sage':
        return '初めまして、$characterNameと申します。共に成長の道を歩みましょう。';
      default:
        return 'こんにちは！$characterNameです。よろしくね！';
    }
  }
  
  static List<Map<String, dynamic>> _getCoachFeatures(String level) {
    switch (level) {
      case 'advanced':
        return [
          {'id': 'deep_analysis', 'name': '深層分析'},
          {'id': 'custom_plans', 'name': 'カスタムプラン'},
          {'id': 'weekly_reports', 'name': '週次レポート'},
        ];
      case 'expert':
        return [
          {'id': 'predictive_analytics', 'name': '予測分析'},
          {'id': 'behavior_patterns', 'name': '行動パターン認識'},
          {'id': 'scientific_basis', 'name': '科学的根拠'},
          {'id': 'daily_coaching', 'name': '毎日のコーチング'},
        ];
      case 'master':
        return [
          {'id': 'ai_personality', 'name': 'AI人格カスタマイズ'},
          {'id': 'voice_coaching', 'name': '音声コーチング'},
          {'id': 'real_time_support', 'name': 'リアルタイムサポート'},
          {'id': 'unlimited_sessions', 'name': '無制限セッション'},
        ];
      default:
        return [];
    }
  }
  
  static int _getMonthlySessionLimit(String level) {
    switch (level) {
      case 'advanced':
        return 50;
      case 'expert':
        return 200;
      case 'master':
        return -1; // 無制限
      default:
        return 10;
    }
  }
  
  static Future<List<Map<String, dynamic>>> _unlockCoachFeatures(
    String userId,
    String level,
  ) async {
    final features = _getCoachFeatures(level);
    
    for (var feature in features) {
      await _supabase.from('user_coach_features').insert({
        'user_id': userId,
        'feature_id': feature['id'],
        'feature_name': feature['name'],
        'unlocked_at': DateTime.now().toIso8601String(),
      });
    }
    
    return features;
  }
  
  static Map<String, dynamic> _analyzePatterns(List<dynamic> history) {
    // パターン分析ロジック
    return {
      'weekdayPattern': {},
      'timePattern': {},
      'streakPattern': {},
      'gapPattern': {},
    };
  }
  
  static double _calculateSuccessProbability(Map<String, dynamic> patterns) {
    // 機械学習的な成功確率計算（簡略化）
    return 0.65 + Random().nextDouble() * 0.2;
  }
  
  static List<Map<String, dynamic>> _identifyRiskFactors(
    Map<String, dynamic> patterns,
  ) {
    return [
      {'factor': '週末の完了率低下', 'impact': 'high'},
      {'factor': '夜の習慣は不安定', 'impact': 'medium'},
    ];
  }
  
  static List<String> _generateImprovements(
    List<Map<String, dynamic>> riskFactors,
  ) {
    return [
      '週末用の簡易版習慣を設定',
      '習慣の時間を朝に移動',
      'リマインダーを追加設定',
    ];
  }
  
  static List<Map<String, dynamic>> _generatePredictionGraph(
    Map<String, dynamic> patterns,
    int daysAhead,
    double baseProbability,
  ) {
    List<Map<String, dynamic>> data = [];
    final random = Random();
    
    for (int i = 0; i < daysAhead; i++) {
      final date = DateTime.now().add(Duration(days: i));
      final probability = baseProbability + (random.nextDouble() - 0.5) * 0.1;
      
      data.add({
        'date': date.toIso8601String(),
        'probability': probability.clamp(0.0, 1.0),
        'confidence': 0.8 - (i * 0.05),
      });
    }
    
    return data;
  }
  
  static double _calculateConfidence(int sampleSize) {
    // サンプルサイズに基づく信頼度
    return (sampleSize / 30.0).clamp(0.3, 0.95);
  }
  
  static Future<Map<String, dynamic>> _getCompletionData(String userId) async {
    // 完了データの取得と分析
    return {
      'totalHabits': 0,
      'averageCompletionRate': 0.0,
      'timeDistribution': {},
    };
  }
  
  static Map<String, List<String>> _calculateOptimalTimes(
    List<dynamic> habits,
    Map<String, dynamic> completionData,
  ) {
    // 各習慣の最適時間を計算
    return {};
  }
  
  static List<Map<String, dynamic>> _suggestPriorities(
    List<dynamic> habits,
    Map<String, dynamic> completionData,
  ) {
    // 優先順位の提案
    return [];
  }
  
  static List<Map<String, dynamic>> _suggestGroupings(List<dynamic> habits) {
    // 習慣のグループ化提案
    return [];
  }
  
  static Map<String, dynamic> _generateOptimizedSchedule(
    List<dynamic> habits,
    Map<String, List<String>> optimalTimes,
    List<Map<String, dynamic>> priorities,
    List<Map<String, dynamic>> groupings,
  ) {
    // 最適化されたスケジュールの生成
    return {
      'morning': [],
      'afternoon': [],
      'evening': [],
      'flexible': [],
    };
  }
  
  static String _analyzeIntent(String message) {
    // 簡単なインテント分析
    if (message.contains('できない') || message.contains('難しい')) {
      return 'difficulty';
    } else if (message.contains('やる気') || message.contains('モチベーション')) {
      return 'motivation';
    } else if (message.contains('時間') || message.contains('いつ')) {
      return 'timing';
    } else {
      return 'general';
    }
  }
  
  static Map<String, dynamic> _buildContext(
    String userId,
    String intent,
    Map<String, dynamic>? providedContext,
    List<Map<String, dynamic>> history,
  ) {
    return {
      'userId': userId,
      'intent': intent,
      'history': history,
      ...?providedContext,
    };
  }
  
  static Future<List<Map<String, dynamic>>> _getChatHistory(String sessionId) async {
    final history = await _supabase
        .from('ai_chat_history')
        .select()
        .eq('session_id', sessionId)
        .order('created_at');
    
    return List<Map<String, dynamic>>.from(history ?? []);
  }
  
  static Future<Map<String, dynamic>> _generateChatResponse({
    required String message,
    required String intent,
    required Map<String, dynamic> context,
    required List<Map<String, dynamic>> history,
    required String coachLevel,
  }) async {
    // チャット応答の生成（実際にはLLM APIを使用）
    String responseMessage = '';
    List<String> suggestions = [];
    String emotion = 'neutral';
    List<String> actionItems = [];
    
    switch (intent) {
      case 'difficulty':
        responseMessage = 'それは大変ですね。一緒に解決策を見つけましょう。';
        suggestions = ['習慣を小さくする', 'サポートを求める', '代替案を考える'];
        emotion = 'empathetic';
        actionItems = ['難易度の見直し', 'スケジュール調整'];
        break;
      
      case 'motivation':
        responseMessage = 'モチベーションの波は自然なことです。';
        suggestions = ['小さな成功を祝う', '目的を再確認', '仲間を見つける'];
        emotion = 'encouraging';
        actionItems = ['報酬の設定', '進捗の可視化'];
        break;
      
      default:
        responseMessage = 'どんなサポートが必要ですか？';
        suggestions = ['習慣の見直し', '進捗確認', 'アドバイスを求める'];
        emotion = 'helpful';
        actionItems = [];
    }
    
    return {
      'message': responseMessage,
      'suggestions': suggestions,
      'emotion': emotion,
      'actionItems': actionItems,
    };
  }
  
  static Future<void> _saveChatHistory({
    required String userId,
    required String sessionId,
    required String message,
    required Map<String, dynamic> response,
  }) async {
    await _supabase.from('ai_chat_history').insert({
      'user_id': userId,
      'session_id': sessionId,
      'user_message': message,
      'ai_response': response['message'],
      'metadata': {
        'emotion': response['emotion'],
        'suggestions': response['suggestions'],
      },
      'created_at': DateTime.now().toIso8601String(),
    });
  }
  
  static Future<Map<String, dynamic>> _getCharacterReaction(
    String userId,
    String emotion,
  ) async {
    // キャラクターのリアクションを生成
    final reactions = {
      'empathetic': '😢 大丈夫、一緒に頑張ろう',
      'encouraging': '💪 君ならできる！',
      'helpful': '🤝 何でも聞いてね',
      'neutral': '😊 うん、わかった',
    };
    
    return {
      'reaction': reactions[emotion] ?? '😊',
      'animation': 'nod',
    };
  }
}

/// AIコーチレベル
class AICoachLevel {
  final String id;
  final String displayName;
  final int price;
  final bool isPremium;
  
  const AICoachLevel(this.id, this.displayName, this.price, this.isPremium);
}

/// キャラクター人格タイプ
class PersonalityType {
  final String id;
  final String displayName;
  final String description;
  final List<String> traits;
  
  const PersonalityType(this.id, this.displayName, this.description, this.traits);
}