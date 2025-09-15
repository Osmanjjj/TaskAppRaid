import 'package:supabase/supabase.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

void main() async {
  final supabaseUrl = 'https://balvsjizjdqemriufqog.supabase.co';
  final pat = 'sbp_1d284e665421e38189cb968b58bc7ed535553326';
  
  try {
    print('=== Executing Gacha Tables SQL to Supabase ===\n');
    
    // Read SQL file
    final sqlFile = File('create_gacha_tables_fixed.sql');
    final sqlContent = await sqlFile.readAsString();
    
    // Execute via Management API
    final response = await http.post(
      Uri.parse('$supabaseUrl/rest/v1/rpc/query'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $pat',
        'apikey': pat,
      },
      body: json.encode({
        'query': sqlContent
      }),
    );
    
    if (response.statusCode == 200) {
      print('✅ SQL executed successfully!');
      
      // Verify tables
      final client = SupabaseClient(
        supabaseUrl,
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA',
      );
      
      print('\nVerifying created tables:');
      
      final tables = [
        'gacha_pools',
        'gacha_pool_items', 
        'gacha_history',
        'user_characters'
      ];
      
      for (final table in tables) {
        try {
          await client.from(table).select().limit(1);
          print('  ✓ $table - created successfully');
        } catch (e) {
          print('  ✗ $table - not found');
        }
      }
      
      await client.dispose();
    } else {
      print('❌ Failed to execute SQL');
      print('Status: ${response.statusCode}');
      print('Response: ${response.body}');
    }
    
  } catch (e) {
    print('Error: $e');
  }
  
  exit(0);
}