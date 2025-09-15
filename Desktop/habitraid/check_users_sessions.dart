import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== ユーザーとセッション状況 ===\n');
    
    // ユーザー情報を確認
    print('1. ユーザー情報:');
    try {
      final usersResult = await supabase.from('users').select();
      print('   登録ユーザー数: ${usersResult.length}');
      if (usersResult.isNotEmpty) {
        print('   ユーザー一覧:');
        for (var user in usersResult) {
          print('     - ID: ${user['id']}');
          print('       Email: ${user['email']}');
          print('       Username: ${user['username'] ?? 'N/A'}');
          print('       Level: ${user['level'] ?? 1}');
          print('       Experience: ${user['experience'] ?? 0}');
          print('       Created: ${user['created_at']}');
          print('');
        }
      }
    } catch (e) {
      print('   ユーザー情報取得エラー: $e');
    }
    
    // 現在のセッション状況
    print('2. 現在の認証状況:');
    try {
      final session = supabase.auth.currentSession;
      if (session != null) {
        print('   ✓ アクティブなセッションあり');
        print('   ユーザーID: ${session.user.id}');
        print('   Email: ${session.user.email}');
        print('   セッション期限: ${session.expiresAt}');
      } else {
        print('   ✗ アクティブなセッションなし（匿名アクセス）');
      }
    } catch (e) {
      print('   セッション確認エラー: $e');
    }
    
    // クリスタル所持状況
    print('\n3. クリスタル所持状況:');
    try {
      final crystalsResult = await supabase.from('crystals').select();
      print('   クリスタルレコード数: ${crystalsResult.length}');
      for (var crystal in crystalsResult) {
        print('     - ユーザーID: ${crystal['user_id']}');
        print('       青クリスタル: ${crystal['blue_crystals']}');
        print('       緑クリスタル: ${crystal['green_crystals']}');
        print('       金クリスタル: ${crystal['gold_crystals']}');
        print('       虹クリスタル: ${crystal['rainbow_crystals']}');
        print('       最終更新: ${crystal['updated_at']}');
        print('');
      }
    } catch (e) {
      print('   クリスタル情報取得エラー: $e');
    }
    
    // ガチャプールの状況
    print('4. ガチャプール状況:');
    try {
      final poolsResult = await supabase.from('gacha_pools').select();
      print('   アクティブなガチャプール数: ${poolsResult.length}');
      for (var pool in poolsResult) {
        print('     - プール名: ${pool['name']}');
        print('       説明: ${pool['description'] ?? 'N/A'}');
        print('       アクティブ: ${pool['is_active']}');
        print('       コストタイプ: ${pool['cost_type']}');
        print('       単発コスト: ${pool['single_cost']}');
        print('       10連コスト: ${pool['multi_cost']}');
        print('');
      }
    } catch (e) {
      print('   ガチャプール情報取得エラー: $e');
    }
    
    // キャラクター状況
    print('5. キャラクターマスタ状況:');
    try {
      final charactersResult = await supabase.from('characters').select();
      print('   総キャラクター数: ${charactersResult.length}');
      
      // レアリティ別集計
      Map<String, int> rarityCount = {};
      for (var char in charactersResult) {
        String rarity = char['rarity'] ?? 'Unknown';
        rarityCount[rarity] = (rarityCount[rarity] ?? 0) + 1;
      }
      
      print('   レアリティ別:');
      for (var entry in rarityCount.entries) {
        print('     ${entry.key}: ${entry.value}体');
      }
    } catch (e) {
      print('   キャラクター情報取得エラー: $e');
    }
    
  } catch (e) {
    print('一般エラー: $e');
  } finally {
    await supabase.dispose();
    exit(0);
  }
}