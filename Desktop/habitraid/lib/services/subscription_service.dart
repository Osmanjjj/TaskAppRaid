import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class SubscriptionService {
  static SubscriptionService? _instance;
  static SubscriptionService get instance {
    _instance ??= SubscriptionService._();
    return _instance!;
  }
  
  SubscriptionService._();
  
  // プラン名とUUIDのマッピング（初回起動時にデータベースから取得）
  final Map<String, String> _planMapping = {};
  bool _isInitialized = false;
  
  // プランタイプの定義
  static const String planTypeFree = 'free';
  static const String planTypeMonthly = 'premium_monthly';
  static const String planTypeYearly = 'premium_yearly';
  
  /// サービスを初期化してプランIDを取得
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      final plans = await supabase
          .from('subscription_plans')
          .select('id, name, billing_period, price');
      
      // プランが存在しない場合はデフォルトを作成
      if (plans.isEmpty) {
        debugPrint('No subscription plans found, creating defaults...');
        await _createDefaultPlans();
        return;
      }
      
      for (final plan in plans) {
        // billing_periodとpriceでプランを識別
        String planKey;
        if (plan['price'] == 0) {
          planKey = planTypeFree;
        } else if (plan['billing_period'] == 'monthly') {
          planKey = planTypeMonthly;
        } else if (plan['billing_period'] == 'yearly') {
          planKey = planTypeYearly;
        } else {
          continue;
        }
        
        _planMapping[planKey] = plan['id'];
      }
      
      // 必要なプランが不足している場合は作成
      if (!_planMapping.containsKey(planTypeFree) ||
          !_planMapping.containsKey(planTypeMonthly) ||
          !_planMapping.containsKey(planTypeYearly)) {
        debugPrint('Some plans are missing, creating defaults...');
        await _createDefaultPlans();
        return;
      }
      
      _isInitialized = true;
      debugPrint('Subscription plans loaded: $_planMapping');
    } catch (e) {
      debugPrint('Error loading subscription plans: $e');
      // エラーが発生してもアプリが動作するように
      _isInitialized = true;
      // デフォルトの仮IDを設定
      _planMapping[planTypeFree] = 'free-temp-id';
      _planMapping[planTypeMonthly] = 'monthly-temp-id';
      _planMapping[planTypeYearly] = 'yearly-temp-id';
    }
  }
  
  /// デフォルトプランを作成（プランが存在しない場合）
  Future<void> _createDefaultPlans() async {
    try {
      // フリープランを作成/取得
      if (!_planMapping.containsKey(planTypeFree)) {
        final freePlan = await supabase
            .from('subscription_plans')
            .insert({
              'name': 'フリープラン',
              'type': 'basic_premium',
              'price': 0,
              'billing_period': 'lifetime',
              'features': {
                'features': [
                  '基本習慣管理',
                  '毎日のログイン報酬',
                  '基本ガチャ',
                  'ランキング参加',
                  '最大5つの習慣'
                ]
              },
              'is_active': true,
            })
            .select('id')
            .single();
        _planMapping[planTypeFree] = freePlan['id'];
      }
      
      // 月額プランを作成/取得
      if (!_planMapping.containsKey(planTypeMonthly)) {
        final monthlyPlan = await supabase
            .from('subscription_plans')
            .insert({
              'name': 'プレミアム月額',
              'type': 'basic_premium',
              'price': 980,
              'billing_period': 'monthly',
              'features': {
                'features': [
                  'フリープランの全機能',
                  '無制限の習慣登録',
                  '毎日プレミアムガチャ券',
                  '経験値2倍ブースト',
                  'VIPバッジ表示',
                  '広告非表示',
                  '優先サポート'
                ]
              },
              'is_active': true,
            })
            .select('id')
            .single();
        _planMapping[planTypeMonthly] = monthlyPlan['id'];
      }
      
      // 年額プランを作成/取得
      if (!_planMapping.containsKey(planTypeYearly)) {
        final yearlyPlan = await supabase
            .from('subscription_plans')
            .insert({
              'name': 'プレミアム年額',
              'type': 'basic_premium',
              'price': 9800,
              'billing_period': 'yearly',
              'features': {
                'features': [
                  'プレミアム月額の全機能',
                  '2ヶ月分お得',
                  '限定キャラクター獲得',
                  '特別イベント参加権',
                  '年間レポート機能'
                ],
                'discount': '17%お得'
              },
              'is_active': true,
            })
            .select('id')
            .single();
        _planMapping[planTypeYearly] = yearlyPlan['id'];
      }
      
      _isInitialized = true;
      debugPrint('Default subscription plans created: $_planMapping');
    } catch (e) {
      debugPrint('Error creating default plans: $e');
      // エラーが発生してもアプリが動作するように仮IDを設定
      _isInitialized = true;
      if (!_planMapping.containsKey(planTypeFree)) {
        _planMapping[planTypeFree] = 'free-temp-id';
      }
      if (!_planMapping.containsKey(planTypeMonthly)) {
        _planMapping[planTypeMonthly] = 'monthly-temp-id';
      }
      if (!_planMapping.containsKey(planTypeYearly)) {
        _planMapping[planTypeYearly] = 'yearly-temp-id';
      }
    }
  }
  
  /// プランキーからUUIDを取得
  String? getPlanId(String planKey) {
    if (!_isInitialized) {
      debugPrint('SubscriptionService not initialized');
      return null;
    }
    return _planMapping[planKey];
  }
  
  /// ユーザーの現在のサブスクリプション状態を取得
  Future<Map<String, dynamic>?> getCurrentSubscription() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final response = await supabase
          .from('subscriptions')
          .select('*, subscription_plans(*)')
          .eq('user_id', userId)
          .eq('status', 'active')
          .maybeSingle();
      
      return response;
    } catch (e) {
      debugPrint('Error getting current subscription: $e');
      return null;
    }
  }
  
  /// サブスクリプションを作成または更新
  Future<bool> subscribeToPlan(String planKey) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final planId = getPlanId(planKey);
    if (planId == null) {
      debugPrint('Plan not found: $planKey');
      return false;
    }
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ユーザーがログインしていません');
      }
      
      final now = DateTime.now();
      DateTime expiryDate;
      
      // プランに応じて有効期限を設定
      switch (planKey) {
        case planTypeFree:
          // フリープランは無期限
          expiryDate = DateTime(2099, 12, 31);
          break;
        case planTypeMonthly:
          expiryDate = now.add(const Duration(days: 30));
          break;
        case planTypeYearly:
          expiryDate = now.add(const Duration(days: 365));
          break;
        default:
          expiryDate = now.add(const Duration(days: 30));
      }
      
      // 既存のアクティブなサブスクリプションをキャンセル
      await supabase
          .from('subscriptions')
          .update({
            'status': 'cancelled',
            'cancelled_at': now.toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('status', 'active');
      
      // 新しいサブスクリプションを作成
      await supabase.from('subscriptions').insert({
        'user_id': userId,
        'plan_id': planId,
        'status': 'active',
        'started_at': now.toIso8601String(),
        'expires_at': expiryDate.toIso8601String(),
      });
      
      return true;
    } catch (e) {
      debugPrint('Error subscribing to plan: $e');
      return false;
    }
  }
  
  /// サブスクリプションをキャンセル
  Future<bool> cancelSubscription() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('ユーザーがログインしていません');
      }
      
      await supabase
          .from('subscriptions')
          .update({
            'status': 'cancelled',
            'cancelled_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('status', 'active');
      
      return true;
    } catch (e) {
      debugPrint('Error cancelling subscription: $e');
      return false;
    }
  }
  
  /// プレミアムステータスを確認
  Future<bool> isPremium() async {
    final subscription = await getCurrentSubscription();
    if (subscription == null) return false;
    
    final expiresAt = subscription['expires_at'];
    if (expiresAt == null) return false;
    
    final expiryDate = DateTime.parse(expiresAt);
    return expiryDate.isAfter(DateTime.now());
  }
}