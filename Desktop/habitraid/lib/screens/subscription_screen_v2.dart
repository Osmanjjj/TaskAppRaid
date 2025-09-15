import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../main.dart';
import '../services/revenue_cat_service.dart';

class SubscriptionScreenV2 extends StatefulWidget {
  const SubscriptionScreenV2({super.key});

  @override
  State<SubscriptionScreenV2> createState() => _SubscriptionScreenV2State();
}

class _SubscriptionScreenV2State extends State<SubscriptionScreenV2> {
  bool _isLoading = true;
  CustomerInfo? _customerInfo;
  Offerings? _offerings;
  String _currentPlanId = 'free';
  
  @override
  void initState() {
    super.initState();
    _loadSubscriptionData();
  }
  
  Future<void> _loadSubscriptionData() async {
    setState(() => _isLoading = true);
    
    try {
      // RevenueCatを初期化
      await RevenueCatService.initialize();
      
      // 顧客情報と商品情報を取得
      final customerInfo = await RevenueCatService.getCustomerInfo();
      final offerings = await RevenueCatService.getOfferings();
      
      String currentPlan = 'free';
      
      // アクティブなサブスクリプションを確認
      if (customerInfo != null && customerInfo.entitlements.active.isNotEmpty) {
        // エンタイトルメントからプランIDを取得
        final activeEntitlement = customerInfo.entitlements.active.values.first;
        currentPlan = activeEntitlement.identifier;
      }
      
      setState(() {
        _customerInfo = customerInfo;
        _offerings = offerings;
        _currentPlanId = currentPlan;
      });
    } catch (e) {
      debugPrint('サブスクリプションデータ読み込みエラー: $e');
      _showError('サブスクリプション情報の取得に失敗しました');
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _purchaseSubscription(Package package) async {
    // 購入処理中のインジケータを表示
    _showLoadingDialog('購入処理中...');
    
    try {
      final result = await RevenueCatService.purchaseProduct(
        package.storeProduct.identifier,
      );
      
      Navigator.pop(context); // ローディングダイアログを閉じる
      
      if (result.success) {
        _showSuccess('サブスクリプションの購入が完了しました！');
        await _loadSubscriptionData(); // データを再読み込み
      } else {
        _showError(result.error ?? '購入に失敗しました');
      }
    } catch (e) {
      Navigator.pop(context); // ローディングダイアログを閉じる
      _showError('購入処理中にエラーが発生しました');
    }
  }
  
  Future<void> _restorePurchases() async {
    _showLoadingDialog('購入履歴を復元中...');
    
    try {
      final result = await RevenueCatService.restorePurchases();
      
      Navigator.pop(context); // ローディングダイアログを閉じる
      
      if (result.success) {
        _showSuccess('購入履歴の復元が完了しました');
        await _loadSubscriptionData(); // データを再読み込み
      } else {
        _showError(result.error ?? '復元可能な購入が見つかりません');
      }
    } catch (e) {
      Navigator.pop(context); // ローディングダイアログを閉じる
      _showError('復元処理中にエラーが発生しました');
    }
  }
  
  Future<void> _cancelSubscription() async {
    final confirmed = await _showConfirmDialog(
      'サブスクリプション解約',
      'サブスクリプションを解約しますか？\n'
      '有効期限まではプレミアム機能をご利用いただけます。\n\n'
      '※解約は各ストアの設定から行ってください。',
    );
    
    if (confirmed) {
      // iOSの場合
      if (Platform.isIOS) {
        _showInfo(
          'iOSでの解約方法:\n'
          '1. 設定アプリを開く\n'
          '2. Apple ID をタップ\n'
          '3. サブスクリプションをタップ\n'
          '4. HabitRaidを選択\n'
          '5. サブスクリプションをキャンセル',
        );
      }
      // Androidの場合
      else if (Platform.isAndroid) {
        _showInfo(
          'Androidでの解約方法:\n'
          '1. Google Play ストアを開く\n'
          '2. メニュー → 定期購入\n'
          '3. HabitRaidを選択\n'
          '4. 定期購入を解約',
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('プレミアムプラン'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: _restorePurchases,
            tooltip: '購入履歴を復元',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(),
    );
  }
  
  Widget _buildContent() {
    if (_offerings == null || _offerings!.current == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('商品情報を取得できませんでした'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadSubscriptionData,
              child: const Text('再読み込み'),
            ),
          ],
        ),
      );
    }
    
    final currentOffering = _offerings!.current!;
    final packages = currentOffering.availablePackages;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 現在のプラン表示
          if (_customerInfo != null && 
              _customerInfo!.entitlements.active.isNotEmpty)
            _buildCurrentPlanCard(),
          
          const SizedBox(height: 24),
          
          // プレミアムプランの特典
          _buildBenefitsCard(),
          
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
          
          // 利用可能なパッケージを表示
          ...packages.map((package) => _buildPackageCard(package)),
          
          const SizedBox(height: 32),
          
          // 注意事項
          _buildNoticeCard(),
        ],
      ),
    );
  }
  
  Widget _buildCurrentPlanCard() {
    final activeEntitlement = _customerInfo!.entitlements.active.values.first;
    final expirationDate = activeEntitlement.expirationDate;
    
    return Card(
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
              activeEntitlement.identifier,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (expirationDate != null) ...[
              const SizedBox(height: 4),
              Text(
                '有効期限: ${_formatDate(DateTime.parse(expirationDate))}',
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: _cancelSubscription,
              child: const Text(
                'サブスクリプションを管理',
                style: TextStyle(color: Colors.blue),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBenefitsCard() {
    return Card(
      elevation: 4,
      color: Colors.amber.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.diamond, color: Colors.amber),
                SizedBox(width: 8),
                Text(
                  'プレミアム特典',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildBenefitItem('無制限の習慣登録'),
            _buildBenefitItem('結晶獲得量1.5倍'),
            _buildBenefitItem('経験値2倍ブースト'),
            _buildBenefitItem('毎日プレミアムガチャ券'),
            _buildBenefitItem('限定キャラクター獲得'),
            _buildBenefitItem('VIPバッジ表示'),
            _buildBenefitItem('広告非表示'),
            _buildBenefitItem('優先サポート'),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBenefitItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle,
            size: 20,
            color: Colors.green,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPackageCard(Package package) {
    final product = package.storeProduct;
    final isMonthly = package.packageType == PackageType.monthly;
    final isAnnual = package.packageType == PackageType.annual;
    final isPopular = isMonthly; // 月額プランを人気として表示
    
    // 現在アクティブなプランかチェック
    final isCurrentPlan = _customerInfo?.entitlements.active.values
        .any((e) => e.productIdentifier == product.identifier) ?? false;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Stack(
        children: [
          Card(
            elevation: isPopular ? 4 : 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isPopular 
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
                              product.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              product.priceString,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            if (isAnnual)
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
                                child: const Text(
                                  '2ヶ月分お得！',
                                  style: TextStyle(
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
                            '利用中',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: isCurrentPlan
                        ? null
                        : () => _purchaseSubscription(package),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPopular
                          ? Theme.of(context).primaryColor
                          : null,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      isCurrentPlan ? '利用中' : '選択する',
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
          if (isPopular)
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
  
  Widget _buildNoticeCard() {
    return Card(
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
              '• プランの変更は即座に反映されます\n'
              '• 価格はApp Store/Google Playの設定に従います',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
  
  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
  
  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _showInfo(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('解約方法'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
  
  Future<bool> _showConfirmDialog(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('確認'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
  
  String _formatDate(DateTime date) {
    return '${date.year}年${date.month}月${date.day}日';
  }
}