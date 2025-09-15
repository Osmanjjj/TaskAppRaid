import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../services/subscription_service.dart';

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
      id: 'premium_monthly',
      name: 'プレミアム月額',
      price: 980,
      period: '月',
      features: [
        'フリープランの全機能',
        '無制限の習慣登録',
        '毎日プレミアムガチャ券',
        '経験値2倍ブースト',
        'VIPバッジ表示',
        '広告非表示',
        '優先サポート',
      ],
      isPopular: true,
    ),
    SubscriptionPlan(
      id: 'premium_yearly',
      name: 'プレミアム年額',
      price: 9800,
      period: '年',
      features: [
        'プレミアム月額の全機能',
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
      
      // サブスクリプション状態を取得
      final response = await supabase
          .from('subscriptions')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      
      if (response != null) {
        setState(() {
          _currentPlan = response['plan_id'];
          _expiryDate = response['expires_at'] != null 
              ? DateTime.parse(response['expires_at'])
              : null;
        });
      } else {
        setState(() {
          _currentPlan = 'free';
        });
      }
    } catch (e) {
      debugPrint('サブスクリプション読み込みエラー: $e');
      setState(() {
        _currentPlan = 'free';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  Future<void> _subscribeToPlan(String planId) async {
    if (planId == 'free') return;
    
    // 実装: 実際の課金処理はApp Store/Google Playと連携が必要
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('サブスクリプション'),
        content: Text(
          '${_plans.firstWhere((p) => p.id == planId).name}に登録しますか？\n\n'
          '※ 実際の課金処理は実装されていません。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // SubscriptionServiceを使って登録
              try {
                final success = await _subscriptionService.subscribeToPlan(planId);
                
                if (success) {
                  final expiryDate = planId.contains('monthly')
                      ? DateTime.now().add(const Duration(days: 30))
                      : DateTime.now().add(const Duration(days: 365));
                  
                  setState(() {
                    _currentPlan = planId;
                    _expiryDate = expiryDate;
                  });
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${_plans.firstWhere((p) => p.id == planId).name}に登録しました'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } else {
                  throw Exception('サブスクリプションの登録に失敗しました');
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
              }
            },
            child: const Text('登録する'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _cancelSubscription() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('サブスクリプション解約'),
        content: const Text(
          'サブスクリプションを解約しますか？\n'
          '有効期限まではプレミアム機能をご利用いただけます。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              
              try {
                final success = await _subscriptionService.cancelSubscription();
                
                if (success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('サブスクリプションを解約しました'),
                    ),
                  );
                  _loadSubscriptionStatus();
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
              }
            },
            child: const Text(
              '解約する',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('サブスクリプション'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 現在のプラン
                  if (_currentPlan != null && _currentPlan != 'free')
                    Card(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Theme.of(context).primaryColor,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  '現在のプラン',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _plans.firstWhere((p) => p.id == _currentPlan).name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_expiryDate != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '有効期限: ${_formatDate(_expiryDate!)}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _cancelSubscription,
                              child: const Text(
                                'サブスクリプションを解約',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                  
                  // プランリスト
                  const Text(
                    'プランを選択',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  ..._plans.map((plan) => _buildPlanCard(plan)).toList(),
                  
                  const SizedBox(height: 32),
                  
                  // 注意事項
                  Card(
                    color: Colors.blue.withOpacity(0.1),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue),
                              SizedBox(width: 8),
                              Text(
                                '注意事項',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            '• サブスクリプションは自動更新されます\n'
                            '• いつでも解約可能です\n'
                            '• 解約後も有効期限まで利用可能です\n'
                            '• プランの変更は即座に反映されます',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
  
  Widget _buildPlanCard(SubscriptionPlan plan) {
    final isCurrentPlan = _currentPlan == plan.id;
    final isFree = plan.id == 'free';
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Stack(
        children: [
          Card(
            elevation: plan.isPopular ? 4 : 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: plan.isPopular 
                    ? Theme.of(context).primaryColor 
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            const SizedBox(height: 4),
                            if (plan.price == 0)
                              const Text(
                                '無料',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              )
                            else
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  const Text(
                                    '¥',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    plan.price.toString(),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    ' / ${plan.period}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            if (plan.discount != null)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  plan.discount!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (isCurrentPlan)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '現在のプラン',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  // 機能リスト
                  ...plan.features.map((feature) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 20,
                          color: plan.isPopular 
                              ? Theme.of(context).primaryColor
                              : Colors.green,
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
                              ? 'デフォルト'
                              : '選択する',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // 人気バッジ
          if (plan.isPopular)
            Positioned(
              top: 0,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: const Text(
                  '人気',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  String _formatDate(DateTime date) {
    return '${date.year}年${date.month}月${date.day}日';
  }
}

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