import 'package:supabase/supabase.dart';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(supabaseUrl, supabaseAnonKey);
  
  try {
    print('=== 関数の存在確認 ===\n');
    
    // 各関数をテスト呼び出し（存在確認目的）
    final functions = [
      'perform_gacha',
      'complete_habit',
      'add_crystals',
      'update_user_experience',
      'get_today_habits',
      'get_user_stats'
    ];
    
    for (final funcName in functions) {
      try {
        // テスト用のパラメータでRPC呼び出し
        Map<String, dynamic> testParams = {};
        
        switch (funcName) {
          case 'perform_gacha':
            testParams = {
              'p_user_id': '00000000-0000-0000-0000-000000000000',
              'p_pool_id': '00000000-0000-0000-0000-000000000000',
              'p_count': 1
            };
            break;
          case 'complete_habit':
            testParams = {
              'p_habit_id': '00000000-0000-0000-0000-000000000000',
              'p_user_id': '00000000-0000-0000-0000-000000000000'
            };
            break;
          case 'add_crystals':
            testParams = {
              'p_user_id': '00000000-0000-0000-0000-000000000000',
              'p_blue': 0,
              'p_green': 0,
              'p_gold': 0,
              'p_rainbow': 0
            };
            break;
          case 'update_user_experience':
            testParams = {
              'p_user_id': '00000000-0000-0000-0000-000000000000',
              'p_points': 100
            };
            break;
          case 'get_today_habits':
            testParams = {
              'p_user_id': '00000000-0000-0000-0000-000000000000'
            };
            break;
          case 'get_user_stats':
            testParams = {
              'p_user_id': '00000000-0000-0000-0000-000000000000'
            };
            break;
        }
        
        final result = await supabase.rpc(funcName, params: testParams);
        print('✓ $funcName 関数が存在します');
        
      } catch (e) {
        String errorMessage = e.toString();
        if (errorMessage.contains('does not exist') || 
            errorMessage.contains('function') && errorMessage.contains('not found')) {
          print('✗ $funcName 関数が存在しません');
        } else {
          print('▲ $funcName 関数は存在するが、テストパラメータでエラー: ${errorMessage.substring(0, 100)}...');
        }
      }
    }
    
    print('\n=== RLS（Row Level Security）設定の確認 ===\n');
    
    // 認証なしでテーブルにアクセスしてRLS設定を確認
    final tablesWithRls = [
      'habits',
      'user_characters', 
      'crystals',
      'gacha_history'
    ];
    
    for (final table in tablesWithRls) {
      try {
        final result = await supabase
            .from(table)
            .select()
            .limit(1);
        print('⚠️  $table: RLSが無効化されているか、パブリックアクセス可能');
      } catch (e) {
        if (e.toString().contains('RLS') || 
            e.toString().contains('policy') ||
            e.toString().contains('permission')) {
          print('✓ $table: RLSが正しく設定されています');
        } else {
          print('? $table: ${e.toString().substring(0, 50)}...');
        }
      }
    }
    
  } catch (e) {
    print('一般エラー: $e');
  } finally {
    await supabase.dispose();
    exit(0);
  }
}