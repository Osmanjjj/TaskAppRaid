import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../services/subscription_service.dart';
import '../services/purchase_manager.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _isLoading = true;
  String? _currentPlan;
  DateTime? _expiryDate;
  final _subscriptionService = SubscriptionService.instance;
  
  final List<SubscriptionPlan> _plans = [
    SubscriptionPlan(
      id: 'free',
      name: 'フリープラン',
      price: 0,
      period: '永久',
      features: [
        '基本習慣管理',
        '毎日のログイン報酬',
        '基本ガチャ',
        'ランキング参加',
        '最大5つの習慣',
      ],
      isPopular: false,
    ),
    SubscriptionPlan(
      id: 'habitraid_pro_monthly',
      name: 'HabitRaid Pro',
      price: 650,
      period: '月',
      features: [
        'フリープランの全機能',
        '広告非表示',
        '結晶2倍ボーナス',
        'プロ限定キャラ',
        '無制限習慣登録',
        'レイド報酬2倍',
        '優先サポート',
      ],
      isPopular: true,
    ),
    SubscriptionPlan(
      id: 'habitraid_pro_yearly',
      name: 'HabitRaid Pro 年額',
      price: 6500,
      period: '年',
      features: [
        'HabitRaid Proの全機能',
        '2ヶ月分お得',
        '限定キャラクター獲得',
        '特別イベント参加権',
        '年間レポート機能',
      ],
      isPopular: false,
      discount: '17%お得',
    ),
  ];
  
  @override
  void initState() {
    super.initState();
    _initializeAndLoadStatus();
  }
  
  Future<void> _initializeAndLoadStatus() async {
    try {
      await _subscriptionService.initialize();
      await _loadSubscriptionStatus();
    } catch (e) {
      debugPrint('Initialization error: $e');
      // エラーが発生してもローディングを終了
      if (mounted) {
        setState(() {
          _isLoading = false;
          _currentPlan = 'free';
        });
      }
    }
  }
  
  Future<void> _loadSubscriptionStatus() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // RevenueCat経由でプレミアムステータスをチェック
      final isPremium = await PurchaseManager.isPremium();
      
      setState(() {
        _currentPlan = isPremium ? 'habitraid_pro_monthly' : 'free';
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Failed to load subscription status: $e');
      setState(() {
        _isLoading = false;
        _currentPlan = 'free';
      });
    }
  }
  
  Future<void> _subscribeToPlan(String planId) async {
    if (planId == 'free') return;
    
    // RevenueCat APIキーチェック
    final apiKey = PurchaseManager.isInitialized;
    if (!apiKey) {
      // テストモード警告ダイアログ
      _showTestModeDialog(planId);
      return;
    }
    
    // 実際の購入確認ダイアログ
    _showPurchaseConfirmationDialog(planId);
  }
  
  void _showTestModeDialog(String planId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('課金機能の設定'),
        icon: const Icon(Icons.info_outline, color: Colors.orange, size: 48),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '現在、課金機能はテストモードで動作しています。',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text('本番環境で使用するには：'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('1. RevenueCatアカウント作成'),
                  Text('2. APIキーの設定'),
                  Text('3. ストアでの商品登録'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'テストとして続行しますか？',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _performMockPurchase(planId);
            },
            icon: const Icon(Icons.science, size: 16),
            label: const Text('テスト購入'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }
  
  void _showPurchaseConfirmationDialog(String planId) {
    final plan = _plans.firstWhere((p) => p.id == planId);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('サブスクリプション購入'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              plan.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '¥${plan.price} / ${plan.period}',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 16),
            const Text('以下の特典が利用可能になります：'),
            const SizedBox(height: 8),
            ...plan.features.take(3).map((feature) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 16, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature, style: const TextStyle(fontSize: 14))),
                ],
              ),
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _performPurchase(planId);
            },
            child: const Text('購入する'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performPurchase(String planId) async {
    setState(() => _isLoading = true);
    
    try {
      final isYearly = planId.contains('yearly');
      final success = await PurchaseManager.purchasePremium(isYearly: isYearly);
      
      if (success) {
        setState(() {
          _currentPlan = planId;
          _expiryDate = isYearly
              ? DateTime.now().add(const Duration(days: 365))
              : DateTime.now().add(const Duration(days: 30));
        });
        
        if (mounted) {
          // テスト購入として完了した場合のメッセージ
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Text('テスト購入として処理しました'),
                ],
              ),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: '詳細',
                textColor: Colors.white,
                onPressed: () {
                  _showRevenueCatSetupInfo();
                },
              ),
            ),
          );
        }
      } else {
        // 購入がキャンセルされた場合、設定情報を表示
        if (mounted) {
          _showRevenueCatSetupInfo();
        }
      }
    } catch (e) {
      if (mounted) {
        // エラーの場合も設定情報を表示
        _showRevenueCatSetupInfo();
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  void _showRevenueCatSetupInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('RevenueCat設定が必要'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '決済機能を有効にするには、以下の設定が必要です：',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildSetupStep('1', 'RevenueCat Dashboard', 
                'https://app.revenuecat.com にログイン'),
              _buildSetupStep('2', 'Products作成', 
                'habitraid_pro_monthly (¥650)'),
              _buildSetupStep('3', 'Entitlements設定', 
                '"premium"エンタイトルメントを作成'),
              _buildSetupStep('4', 'Offerings設定', 
                'デフォルトOfferingに商品を追加'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('💡 現在の状態', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('• APIキーは設定済み ✅'),
                    Text('• 商品設定が未完了 ⚠️'),
                    Text('• テストモードで動作中 🔧'),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // テスト購入を実行
              _performMockPurchase(_currentPlan ?? 'habitraid_pro_monthly');
            },
            child: const Text('テスト購入'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSetupStep(String number, String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.orange,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performMockPurchase(String planId) async {
    setState(() => _isLoading = true);
    
    try {
      // モック購入をシミュレート
      await Future.delayed(const Duration(seconds: 1));
      
      final success = await _subscriptionService.subscribeToPlan(planId);
      
      if (success) {
        final isYearly = planId.contains('yearly');
        setState(() {
          _currentPlan = planId;
          _expiryDate = isYearly
              ? DateTime.now().add(const Duration(days: 365))
              : DateTime.now().add(const Duration(days: 30));
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.science, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Text('テスト購入が完了しました'),
                ],
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('エラー: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _restorePurchases() async {
    setState(() => _isLoading = true);
    
    try {
      final restored = await PurchaseManager.restorePurchases();
      
      if (restored) {
        await _loadSubscriptionStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('購入情報を復元しました'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('復元可能な購入情報がありません'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('復元エラー: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('サブスクリプション'),
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('サブスクリプション'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _restorePurchases,
            icon: const Icon(Icons.restore, color: Colors.white),
            label: const Text('復元', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 現在のプラン表示
              if (_currentPlan != 'free') ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade400, Colors.purple.shade600],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.diamond, color: Colors.white, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '現在のプラン',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _plans.firstWhere((p) => p.id == _currentPlan).name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              
              // プランカード
              ...(_plans.map((plan) => _buildPlanCard(plan))),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildPlanCard(SubscriptionPlan plan) {
    final isCurrentPlan = _currentPlan == plan.id;
    final isFree = plan.id == 'free';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(
          color: isCurrentPlan 
              ? Theme.of(context).primaryColor 
              : plan.isPopular 
                ? Colors.orange 
                : Colors.grey.shade300,
          width: isCurrentPlan || plan.isPopular ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: Stack(
        children: [
          // 人気バッジ
          if (plan.isPopular)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                  ),
                ),
                child: const Text(
                  'おすすめ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          
          // カード内容
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ヘッダー
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (plan.discount != null)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                plan.discount!,
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          plan.price == 0 ? '無料' : '¥${plan.price}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: plan.price == 0 
                                ? Colors.green 
                                : Theme.of(context).primaryColor,
                          ),
                        ),
                        Text(
                          plan.period,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // 特典リスト
                ...plan.features.map((feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green.shade400,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )),
                
                const SizedBox(height: 16),
                
                // アクションボタン
                ElevatedButton(
                  onPressed: isCurrentPlan || isFree
                      ? null
                      : () => _subscribeToPlan(plan.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: plan.isPopular
                        ? Theme.of(context).primaryColor
                        : null,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    isCurrentPlan
                        ? '利用中'
                        : isFree
                            ? 'フリープラン'
                            : '登録する',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// プランモデル
class SubscriptionPlan {
  final String id;
  final String name;
  final int price;
  final String period;
  final List<String> features;
  final bool isPopular;
  final String? discount;

  SubscriptionPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.period,
    required this.features,
    required this.isPopular,
    this.discount,
  });
}