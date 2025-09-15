import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../main.dart';

class RevenueCatService {
  static const String _apiKeyIOS = 'YOUR_IOS_API_KEY'; // RevenueCatダッシュボードから取得
  static const String _apiKeyAndroid = 'YOUR_ANDROID_API_KEY'; // RevenueCatダッシュボードから取得
  
  // 商品ID（RevenueCatダッシュボードで設定）
  static const String premiumMonthlyId = 'premium_monthly';
  static const String premiumYearlyId = 'premium_yearly';
  static const String guildPremiumId = 'guild_premium';
  static const String battlePassId = 'battle_pass';
  
  static bool _isInitialized = false;
  
  /// RevenueCatを初期化
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      await Purchases.setLogLevel(LogLevel.debug);
      
      late PurchasesConfiguration configuration;
      if (Platform.isIOS) {
        configuration = PurchasesConfiguration(_apiKeyIOS);
      } else if (Platform.isAndroid) {
        configuration = PurchasesConfiguration(_apiKeyAndroid);
      } else {
        print('Unsupported platform for RevenueCat');
        return;
      }
      
      await Purchases.configure(configuration);
      
      // ユーザーIDを設定（Supabase認証と連携）
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        await Purchases.logIn(userId);
      }
      
      _isInitialized = true;
      print('RevenueCat initialized successfully');
    } catch (e) {
      print('Failed to initialize RevenueCat: $e');
    }
  }
  
  /// 現在のユーザーの購読状態を取得
  static Future<CustomerInfo?> getCustomerInfo() async {
    try {
      if (!_isInitialized) await initialize();
      return await Purchases.getCustomerInfo();
    } catch (e) {
      print('Error getting customer info: $e');
      return null;
    }
  }
  
  /// アクティブな購読を確認
  static Future<bool> hasActiveSubscription() async {
    try {
      final customerInfo = await getCustomerInfo();
      if (customerInfo == null) return false;
      
      // アクティブな購読があるか確認
      return customerInfo.entitlements.active.isNotEmpty;
    } catch (e) {
      print('Error checking subscription: $e');
      return false;
    }
  }
  
  /// 特定のエンタイトルメントがアクティブか確認
  static Future<bool> hasEntitlement(String entitlementId) async {
    try {
      final customerInfo = await getCustomerInfo();
      if (customerInfo == null) return false;
      
      return customerInfo.entitlements.active.containsKey(entitlementId);
    } catch (e) {
      print('Error checking entitlement: $e');
      return false;
    }
  }
  
  /// 利用可能な商品を取得
  static Future<Offerings?> getOfferings() async {
    try {
      if (!_isInitialized) await initialize();
      return await Purchases.getOfferings();
    } catch (e) {
      print('Error getting offerings: $e');
      return null;
    }
  }
  
  /// 商品を購入
  static Future<PurchaseResult> purchaseProduct(String productId) async {
    try {
      if (!_isInitialized) await initialize();
      
      final offerings = await getOfferings();
      if (offerings == null || offerings.current == null) {
        return PurchaseResult(
          success: false,
          error: '商品情報を取得できませんでした',
        );
      }
      
      // 商品を探す
      Package? package;
      for (final offering in offerings.all.values) {
        package = offering.availablePackages.firstWhere(
          (p) => p.storeProduct.identifier == productId,
          orElse: () => offering.availablePackages.first,
        );
        if (package != null) break;
      }
      
      if (package == null) {
        return PurchaseResult(
          success: false,
          error: '指定された商品が見つかりません',
        );
      }
      
      // 購入処理
      final customerInfo = await Purchases.purchasePackage(package);
      
      // 購入成功をSupabaseに記録
      await _recordPurchase(productId, customerInfo);
      
      return PurchaseResult(
        success: true,
        customerInfo: customerInfo,
      );
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      
      String errorMessage;
      switch (errorCode) {
        case PurchasesErrorCode.purchaseCancelledError:
          errorMessage = '購入がキャンセルされました';
          break;
        case PurchasesErrorCode.purchaseNotAllowedError:
          errorMessage = '購入が許可されていません';
          break;
        case PurchasesErrorCode.purchaseInvalidError:
          errorMessage = '無効な購入です';
          break;
        case PurchasesErrorCode.productNotAvailableForPurchaseError:
          errorMessage = 'この商品は現在購入できません';
          break;
        case PurchasesErrorCode.productAlreadyPurchasedError:
          errorMessage = 'すでに購入済みです';
          break;
        case PurchasesErrorCode.receiptAlreadyInUseError:
          errorMessage = 'このレシートは既に使用されています';
          break;
        case PurchasesErrorCode.networkError:
          errorMessage = 'ネットワークエラーが発生しました';
          break;
        default:
          errorMessage = 'エラーが発生しました: ${e.message}';
      }
      
      return PurchaseResult(
        success: false,
        error: errorMessage,
      );
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: '予期しないエラーが発生しました: $e',
      );
    }
  }
  
  /// 購入を復元
  static Future<PurchaseResult> restorePurchases() async {
    try {
      if (!_isInitialized) await initialize();
      
      final customerInfo = await Purchases.restorePurchases();
      
      if (customerInfo.entitlements.active.isEmpty) {
        return PurchaseResult(
          success: false,
          error: '復元可能な購入がありません',
        );
      }
      
      return PurchaseResult(
        success: true,
        customerInfo: customerInfo,
      );
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: '購入の復元に失敗しました: $e',
      );
    }
  }
  
  /// 購入記録をSupabaseに保存
  static Future<void> _recordPurchase(String productId, CustomerInfo customerInfo) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // サブスクリプションテーブルを更新
      await supabase.from('subscriptions').upsert({
        'user_id': userId,
        'product_id': productId,
        'is_active': true,
        'purchased_at': DateTime.now().toIso8601String(),
        'expires_at': customerInfo.latestExpirationDate,
        'updated_at': DateTime.now().toIso8601String(),
      });
      
      // プレミアム特典を付与（結晶ボーナスなど）
      if (productId == premiumMonthlyId || productId == premiumYearlyId) {
        await _grantPremiumBenefits(userId);
      }
    } catch (e) {
      print('Error recording purchase: $e');
    }
  }
  
  /// プレミアム特典を付与
  static Future<void> _grantPremiumBenefits(String userId) async {
    try {
      // 結晶ボーナスを付与
      await supabase.rpc('add_premium_crystals', params: {
        'p_user_id': userId,
        'p_rainbow_crystals': 10,
      });
      
      // プレミアムフラグを更新
      await supabase.from('users').update({
        'is_premium': true,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
    } catch (e) {
      print('Error granting premium benefits: $e');
    }
  }
  
  /// ユーザーがログアウトした時の処理
  static Future<void> logout() async {
    try {
      if (!_isInitialized) return;
      await Purchases.logOut();
    } catch (e) {
      print('Error during RevenueCat logout: $e');
    }
  }
}

/// 購入結果クラス
class PurchaseResult {
  final bool success;
  final String? error;
  final CustomerInfo? customerInfo;
  
  PurchaseResult({
    required this.success,
    this.error,
    this.customerInfo,
  });
}

/// Platform判定のためのヘルパークラス  
class Platform {
  static bool get isIOS => defaultTargetPlatform == TargetPlatform.iOS;
  static bool get isAndroid => defaultTargetPlatform == TargetPlatform.android;
}