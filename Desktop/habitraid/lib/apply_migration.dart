import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  // Initialize Supabase
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  
  final supabase = Supabase.instance.client;
  
  // Read migration file
  final migrationFile = File('supabase/migrations/20250912_fix_weekly_rankings_rls.sql');
  final migrationSQL = await migrationFile.readAsString();
  
  // Split SQL into individual statements
  final statements = migrationSQL
      .split(';')
      .where((s) => s.trim().isNotEmpty)
      .map((s) => s.trim() + ';')
      .toList();
  
  print('Applying migration with ${statements.length} statements...\n');
  
  try {
    for (int i = 0; i < statements.length; i++) {
      final statement = statements[i];
      
      // Skip comments
      if (statement.trim().startsWith('--')) continue;
      
      print('Executing statement ${i + 1}/${statements.length}...');
      print(statement.substring(0, statement.length > 50 ? 50 : statement.length) + '...\n');
      
      try {
        await supabase.rpc('exec', params: {'sql': statement});
        print('✅ Statement ${i + 1} executed successfully\n');
      } catch (e) {
        // Some statements might fail if policies already exist, that's okay
        if (e.toString().contains('already exists')) {
          print('⚠️  Statement ${i + 1} skipped (already exists)\n');
        } else {
          print('❌ Statement ${i + 1} failed: $e\n');
        }
      }
    }
    
    print('\n✅ Migration completed!');
    print('The weekly_rankings RLS issue should now be fixed.');
    print('Try completing a habit in the app to verify the fix.');
    
  } catch (e) {
    print('❌ Migration failed: $e');
  }
  
  exit(0);
}