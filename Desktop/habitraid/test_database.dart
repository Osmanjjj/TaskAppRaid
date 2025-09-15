import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  // Supabase初期化
  await Supabase.initialize(
    url: 'https://wuptvqnmxyzmqvpgbmng.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind1cHR2cW5teHl6bXF2cGdibW5nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzYzMTIyMTgsImV4cCI6MjA1MTg4ODIxOH0.8yrNMnQOL7gMfIToXPvnG7a6HVvRrKc-Uk_1sR8Lohs',
  );
  
  final supabase = Supabase.instance.client;
  
  // ユーザー情報を確認
  final user = supabase.auth.currentUser;
  print('Current user ID: ${user?.id}');
  print('Current user email: ${user?.email}');
  
  if (user != null) {
    // 習慣データを確認
    try {
      final habitsResponse = await supabase
          .from('habits')
          .select()
          .eq('user_id', user.id);
      
      print('\n=== Habits in database ===');
      print('Total habits: ${(habitsResponse as List).length}');
      
      for (var habit in habitsResponse) {
        print('- ${habit['title']} (ID: ${habit['id']}, Active: ${habit['is_active']})');
      }
      
      // usersテーブルを確認
      final userResponse = await supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      
      print('\n=== User profile ===');
      print('Username: ${userResponse?['username']}');
      print('Level: ${userResponse?['level']}');
      print('Experience: ${userResponse?['experience']}');
      
    } catch (e) {
      print('Error: $e');
    }
  }
}