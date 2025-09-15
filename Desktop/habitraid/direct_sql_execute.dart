import 'dart:io';
import 'package:postgres/postgres.dart';

void main() async {
  // Direct database connection using service role credentials
  final connection = PostgreSQLConnection(
    'db.balvsjizjdqemriufqog.supabase.co',
    5432,
    'postgres',
    username: 'postgres',
    password: 'Hiyukirinrinmaru1102', // Use your actual database password
    useSSL: true,
  );

  try {
    print('Connecting to Supabase database...');
    await connection.open();
    print('Connected successfully!\n');

    // Read SQL file
    final sqlFile = File('create_gacha_tables_fixed.sql');
    final sqlContent = await sqlFile.readAsString();
    
    // Split SQL into individual statements
    final statements = sqlContent
        .split(';')
        .where((s) => s.trim().isNotEmpty && !s.trim().startsWith('--'))
        .map((s) => s.trim())
        .toList();
    
    print('Executing ${statements.length} SQL statements...\n');
    
    for (int i = 0; i < statements.length; i++) {
      final stmt = statements[i];
      
      if (stmt.trim().isEmpty) continue;
      
      try {
        print('Statement ${i + 1}: ${stmt.substring(0, stmt.length > 50 ? 50 : stmt.length)}...');
        await connection.execute(stmt);
        print('  ✓ Success\n');
      } catch (e) {
        print('  ✗ Error: $e\n');
      }
    }
    
    // Verify tables
    print('\nVerifying tables:');
    final tables = ['gacha_pools', 'gacha_pool_items', 'gacha_history', 'user_characters'];
    
    for (final table in tables) {
      final result = await connection.query(
        "SELECT COUNT(*) FROM information_schema.tables WHERE table_name = @table",
        substitutionValues: {'table': table}
      );
      
      if (result.isNotEmpty && result.first[0] == 1) {
        print('  ✓ $table exists');
      } else {
        print('  ✗ $table not found');
      }
    }
    
  } catch (e) {
    print('Connection error: $e');
  } finally {
    await connection.close();
  }
}