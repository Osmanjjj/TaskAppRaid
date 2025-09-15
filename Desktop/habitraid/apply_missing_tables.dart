import 'package:supabase/supabase.dart';
import 'dart:io';

void main(List<String> arguments) async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA';
  
  final supabase = SupabaseClient(
    supabaseUrl, 
    supabaseAnonKey,
    authOptions: AuthClientOptions(
      autoRefreshToken: false,
    ),
  );
  
  try {
    print('=== Creating Missing Tables for HabitRaid ===\n');
    
    // Read SQL file
    final sqlFile = File('create_missing_tables.sql');
    final sqlContent = await sqlFile.readAsString();
    
    print('SQL file loaded successfully.');
    print('Please execute the following SQL in your Supabase SQL Editor:\n');
    print('=' * 60);
    print(sqlContent);
    print('=' * 60);
    
    print('\n\nTo apply these changes:');
    print('1. Go to https://supabase.com/dashboard/project/balvsjizjdqemriufqog/sql');
    print('2. Copy the SQL above');
    print('3. Paste and execute in the SQL Editor');
    print('4. All missing tables will be created');
    
    // Verify current tables
    print('\n\nCurrent tables in database:');
    final tables = ['users', 'characters', 'habits', 'crystals', 'gacha_pools', 
                   'guilds', 'guild_members', 'subscriptions', 'channels', 'messages'];
    
    for (final table in tables) {
      try {
        await supabase.from(table).select().limit(1);
        print('  ✓ $table');
      } catch (e) {
        print('  ✗ $table (not found)');
      }
    }
    
  } catch (e) {
    print('Error: $e');
  } finally {
    await supabase.dispose();
  }
  
  exit(0);
}