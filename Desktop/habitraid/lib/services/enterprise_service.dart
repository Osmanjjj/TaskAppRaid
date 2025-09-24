import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

// 企業プラン管理サービス
class EnterpriseService {
  static final _supabase = supabase;
  
  // 企業アカウントを作成
  static Future<Map<String, dynamic>?> createEnterpriseAccount({
    required String companyName,
    required String adminEmail,
    required int employeeCount,
    String? industry,
    String? companySize,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('管理者のログインが必要です');
      
      // 企業アカウントを作成
      final response = await _supabase
          .from('enterprise_accounts')
          .insert({
            'company_name': companyName,
            'admin_user_id': userId,
            'admin_email': adminEmail,
            'employee_count': employeeCount,
            'industry': industry,
            'company_size': companySize,
            'subscription_status': 'trial', // 14日間無料トライアル
            'price_per_user': 1000, // 1人あたり月額1,000円
            'billing_cycle': 'monthly',
            'trial_end_date': DateTime.now().add(const Duration(days: 14)).toIso8601String(),
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      // 企業専用ギルドを作成
      await _createEnterpriseGuild(response['id'], companyName);
      
      // 管理者ダッシュボードアクセス権を付与
      await _grantAdminAccess(userId, response['id']);
      
      return response;
    } catch (e) {
      print('企業アカウント作成エラー: $e');
      return null;
    }
  }
  
  // 企業専用ギルドを作成
  static Future<void> _createEnterpriseGuild(String enterpriseId, String companyName) async {
    try {
      await _supabase
          .from('guilds')
          .insert({
            'name': '$companyName ギルド',
            'description': '$companyNameの社員専用ギルド',
            'is_enterprise': true,
            'enterprise_id': enterpriseId,
            'max_members': 1000, // 企業プランは上限なし
            'features': {
              'custom_boss': true,
              'custom_quests': true,
              'health_analytics': true,
              'export_data': true,
              'priority_support': true,
            },
            'created_at': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      print('企業ギルド作成エラー: $e');
    }
  }
  
  // 管理者ダッシュボードアクセス権付与
  static Future<void> _grantAdminAccess(String userId, String enterpriseId) async {
    try {
      await _supabase
          .from('enterprise_admins')
          .insert({
            'user_id': userId,
            'enterprise_id': enterpriseId,
            'role': 'super_admin',
            'permissions': {
              'view_all_data': true,
              'manage_employees': true,
              'customize_content': true,
              'export_reports': true,
              'billing_management': true,
            },
            'created_at': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      print('管理者権限付与エラー: $e');
    }
  }
  
  // 従業員を招待
  static Future<String?> inviteEmployee({
    required String enterpriseId,
    required String email,
    String? department,
    String? position,
  }) async {
    try {
      // 招待コードを生成
      final inviteCode = _generateInviteCode();
      
      final response = await _supabase
          .from('enterprise_invitations')
          .insert({
            'enterprise_id': enterpriseId,
            'email': email,
            'department': department,
            'position': position,
            'invite_code': inviteCode,
            'status': 'pending',
            'expires_at': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      // 招待メールを送信（実際の実装では SendGrid等を使用）
      await _sendInvitationEmail(email, inviteCode, enterpriseId);
      
      return inviteCode;
    } catch (e) {
      print('従業員招待エラー: $e');
      return null;
    }
  }
  
  // 健康データ分析レポートを取得
  static Future<Map<String, dynamic>?> getHealthAnalytics({
    required String enterpriseId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();
      
      // 企業全体の習慣達成率を集計
      final habitsData = await _supabase
          .from('enterprise_health_metrics')
          .select()
          .eq('enterprise_id', enterpriseId)
          .gte('date', start.toIso8601String())
          .lte('date', end.toIso8601String());
      
      // 部門別の統計
      final departmentStats = await _getDepartmentStats(enterpriseId, start, end);
      
      // 習慣カテゴリー別の分析
      final categoryAnalysis = await _getCategoryAnalysis(enterpriseId, start, end);
      
      // ウェルネススコアの計算
      final wellnessScore = _calculateWellnessScore(habitsData);
      
      return {
        'overall_completion_rate': _calculateCompletionRate(habitsData),
        'active_employees': _countActiveEmployees(habitsData),
        'wellness_score': wellnessScore,
        'department_stats': departmentStats,
        'category_analysis': categoryAnalysis,
        'trends': _analyzeTrends(habitsData),
        'recommendations': _generateRecommendations(wellnessScore),
      };
    } catch (e) {
      print('健康データ分析エラー: $e');
      return null;
    }
  }
  
  // カスタムレイドボス作成
  static Future<Map<String, dynamic>?> createCustomRaidBoss({
    required String enterpriseId,
    required String bossName,
    required String description,
    required int hp,
    required Map<String, dynamic> rewards,
    String? imageUrl,
  }) async {
    try {
      final response = await _supabase
          .from('custom_raid_bosses')
          .insert({
            'enterprise_id': enterpriseId,
            'name': bossName,
            'description': description,
            'hp': hp,
            'image_url': imageUrl,
            'rewards': rewards,
            'is_active': true,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      return response;
    } catch (e) {
      print('カスタムボス作成エラー: $e');
      return null;
    }
  }
  
  // カスタムクエスト作成
  static Future<Map<String, dynamic>?> createCustomQuest({
    required String enterpriseId,
    required String questName,
    required String description,
    required List<Map<String, dynamic>> objectives,
    required Map<String, dynamic> rewards,
    DateTime? deadline,
  }) async {
    try {
      final response = await _supabase
          .from('enterprise_custom_quests')
          .insert({
            'enterprise_id': enterpriseId,
            'name': questName,
            'description': description,
            'objectives': objectives,
            'rewards': rewards,
            'deadline': deadline?.toIso8601String(),
            'status': 'active',
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      return response;
    } catch (e) {
      print('カスタムクエスト作成エラー: $e');
      return null;
    }
  }
  
  // データエクスポート
  static Future<Map<String, dynamic>?> exportData({
    required String enterpriseId,
    required String dataType, // 'health', 'engagement', 'all'
    required String format, // 'csv', 'json', 'pdf'
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ?? DateTime.now().subtract(const Duration(days: 90));
      final end = endDate ?? DateTime.now();
      
      Map<String, dynamic> data = {};
      
      switch (dataType) {
        case 'health':
          data = await _exportHealthData(enterpriseId, start, end);
          break;
        case 'engagement':
          data = await _exportEngagementData(enterpriseId, start, end);
          break;
        case 'all':
          data = {
            'health': await _exportHealthData(enterpriseId, start, end),
            'engagement': await _exportEngagementData(enterpriseId, start, end),
          };
          break;
      }
      
      // フォーマット変換
      final exportUrl = await _formatAndUpload(data, format);
      
      return {
        'export_url': exportUrl,
        'expires_at': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      };
    } catch (e) {
      print('データエクスポートエラー: $e');
      return null;
    }
  }
  
  // 課金管理
  static Future<Map<String, dynamic>?> updateBilling({
    required String enterpriseId,
    required String paymentMethodId,
    String? billingCycle, // 'monthly', 'yearly'
  }) async {
    try {
      final account = await _supabase
          .from('enterprise_accounts')
          .select()
          .eq('id', enterpriseId)
          .single();
      
      final employeeCount = account['employee_count'] ?? 0;
      final pricePerUser = account['price_per_user'] ?? 1000;
      
      // 年払いの場合は10%割引
      final discount = billingCycle == 'yearly' ? 0.9 : 1.0;
      final totalPrice = (employeeCount * pricePerUser * discount).round();
      
      final response = await _supabase
          .from('enterprise_billing')
          .insert({
            'enterprise_id': enterpriseId,
            'payment_method_id': paymentMethodId,
            'billing_cycle': billingCycle ?? 'monthly',
            'employee_count': employeeCount,
            'price_per_user': pricePerUser,
            'discount_rate': 1.0 - discount,
            'total_amount': totalPrice,
            'next_billing_date': _calculateNextBillingDate(billingCycle),
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      return response;
    } catch (e) {
      print('課金更新エラー: $e');
      return null;
    }
  }
  
  // ========== ヘルパー関数 ==========
  
  static String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(8, (i) => chars[DateTime.now().millisecondsSinceEpoch % chars.length]).join();
  }
  
  static Future<void> _sendInvitationEmail(String email, String code, String enterpriseId) async {
    // メール送信の実装（SendGrid等を使用）
    print('招待メール送信: $email, コード: $code');
  }
  
  static Future<List<Map<String, dynamic>>> _getDepartmentStats(
    String enterpriseId,
    DateTime start,
    DateTime end,
  ) async {
    // 部門別統計の取得
    return [];
  }
  
  static Future<List<Map<String, dynamic>>> _getCategoryAnalysis(
    String enterpriseId,
    DateTime start,
    DateTime end,
  ) async {
    // カテゴリー分析の取得
    return [];
  }
  
  static double _calculateWellnessScore(List<dynamic> data) {
    // ウェルネススコアの計算ロジック
    return 85.0;
  }
  
  static double _calculateCompletionRate(List<dynamic> data) {
    // 完了率の計算
    return 78.5;
  }
  
  static int _countActiveEmployees(List<dynamic> data) {
    // アクティブ従業員数のカウント
    return data.length;
  }
  
  static Map<String, dynamic> _analyzeTrends(List<dynamic> data) {
    // トレンド分析
    return {
      'improving': true,
      'rate': 12.5,
    };
  }
  
  static List<String> _generateRecommendations(double score) {
    // スコアに基づく推奨事項の生成
    final recommendations = <String>[];
    
    if (score < 60) {
      recommendations.add('習慣達成率向上のため、リマインダー機能の活用を推奨します');
      recommendations.add('チーム対抗イベントの開催で、モチベーション向上が期待できます');
    } else if (score < 80) {
      recommendations.add('高パフォーマンス部門のベストプラクティスを共有しましょう');
      recommendations.add('カスタムクエストで特定の健康目標を設定してみてください');
    } else {
      recommendations.add('素晴らしい成果です！この調子を維持しましょう');
      recommendations.add('より高度な健康目標にチャレンジしてみてください');
    }
    
    return recommendations;
  }
  
  static Future<Map<String, dynamic>> _exportHealthData(
    String enterpriseId,
    DateTime start,
    DateTime end,
  ) async {
    // 健康データのエクスポート
    return {};
  }
  
  static Future<Map<String, dynamic>> _exportEngagementData(
    String enterpriseId,
    DateTime start,
    DateTime end,
  ) async {
    // エンゲージメントデータのエクスポート
    return {};
  }
  
  static Future<String> _formatAndUpload(Map<String, dynamic> data, String format) async {
    // データのフォーマット変換とアップロード
    return 'https://example.com/export/12345';
  }
  
  static DateTime _calculateNextBillingDate(String? cycle) {
    if (cycle == 'yearly') {
      return DateTime.now().add(const Duration(days: 365));
    }
    return DateTime.now().add(const Duration(days: 30));
  }
}