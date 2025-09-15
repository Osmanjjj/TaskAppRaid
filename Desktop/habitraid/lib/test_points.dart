import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Supabase初期化
  await Supabase.initialize(
    url: 'https://wuptvqnmxyzmqvpgbmng.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind1cHR2cW5teHl6bXF2cGdibW5nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzYzMTIyMTgsImV4cCI6MjA1MTg4ODIxOH0.8yrNMnQOL7gMfIToXPvnG7a6HVvRrKc-Uk_1sR8Lohs',
  );
  
  final supabase = Supabase.instance.client;
  
  // 現在のユーザーを取得
  final user = supabase.auth.currentUser;
  if (user == null) {
    print('ユーザーがログインしていません');
    return;
  }
  
  final userId = user.id;
  print('ユーザーID: $userId');
  print('メールアドレス: ${user.email}');
  
  // 1. usersテーブルの現在の状態を確認
  print('\n=== STEP 1: 現在のユーザーデータ ===');
  try {
    final currentUser = await supabase
        .from('users')
        .select()
        .eq('id', userId)
        .maybeSingle();
    
    if (currentUser != null) {
      print('ユーザー名: ${currentUser['username']}');
      print('レベル: ${currentUser['level']}');
      print('経験値: ${currentUser['experience']}');
      print('総ポイント: ${currentUser['total_points']}');
    } else {
      print('usersテーブルにデータがありません');
      
      // ユーザーデータを作成
      print('\n=== ユーザーデータを作成 ===');
      await supabase.from('users').insert({
        'id': userId,
        'username': user.email?.split('@')[0] ?? 'user',
        'level': 1,
        'experience': 0,
        'total_points': 0,
        'current_stamina': 100,
        'max_stamina': 100,
      });
      print('ユーザーデータを作成しました');
    }
  } catch (e) {
    print('エラー: $e');
  }
  
  // 2. ポイント更新をテスト
  print('\n=== STEP 2: ポイント更新テスト ===');
  try {
    // 現在の値を取得
    final before = await supabase
        .from('users')
        .select('total_points, experience, level')
        .eq('id', userId)
        .single();
    
    print('更新前:');
    print('  総ポイント: ${before['total_points']}');
    print('  経験値: ${before['experience']}');
    print('  レベル: ${before['level']}');
    
    // 100ポイント追加
    const addPoints = 100;
    final newTotalPoints = (before['total_points'] ?? 0) + addPoints;
    final newExperience = (before['experience'] ?? 0) + addPoints;
    final newLevel = (newExperience ~/ 100) + 1;
    
    print('\n更新値:');
    print('  新しい総ポイント: $newTotalPoints (+$addPoints)');
    print('  新しい経験値: $newExperience (+$addPoints)');
    print('  新しいレベル: $newLevel');
    
    // 更新を実行
    final updateResult = await supabase
        .from('users')
        .update({
          'total_points': newTotalPoints,
          'experience': newExperience,
          'level': newLevel,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId)
        .select();
    
    print('\n更新結果: $updateResult');
    
    // 更新後の値を確認
    final after = await supabase
        .from('users')
        .select('total_points, experience, level')
        .eq('id', userId)
        .single();
    
    print('\n更新後:');
    print('  総ポイント: ${after['total_points']}');
    print('  経験値: ${after['experience']}');
    print('  レベル: ${after['level']}');
    
    if (after['total_points'] == newTotalPoints) {
      print('\n✅ ポイント更新成功！');
    } else {
      print('\n❌ ポイント更新失敗');
    }
    
  } catch (e) {
    print('更新エラー: $e');
    print('エラー詳細: ${e.toString()}');
  }
  
  // 3. RLSポリシーの確認
  print('\n=== STEP 3: 権限確認 ===');
  try {
    // 自分のデータを読み取れるか
    final canRead = await supabase
        .from('users')
        .select('id')
        .eq('id', userId);
    print('READ権限: ${canRead != null ? 'OK' : 'NG'}');
    
    // 自分のデータを更新できるか（ダミー更新）
    final canUpdate = await supabase
        .from('users')
        .update({'updated_at': DateTime.now().toIso8601String()})
        .eq('id', userId);
    print('UPDATE権限: OK');
    
  } catch (e) {
    print('権限エラー: $e');
  }
  
  print('\n=== テスト完了 ===');
}