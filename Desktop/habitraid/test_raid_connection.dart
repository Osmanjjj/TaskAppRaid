import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  await Supabase.initialize(
    url: 'https://balvsjizjdqemriufqog.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA',
  );

  final supabase = Supabase.instance.client;
  
  print('Testing raid_bosses connection...');
  
  try {
    // Test 1: Simple select all
    final response1 = await supabase
        .from('raid_bosses')
        .select();
    print('All bosses: $response1');
    
    // Test 2: With filters
    final response2 = await supabase
        .from('raid_bosses')
        .select()
        .eq('is_active', true)
        .eq('defeated', false);
    print('Active bosses: $response2');
    
    // Test 3: First active boss
    final response3 = await supabase
        .from('raid_bosses')
        .select()
        .eq('is_active', true)
        .eq('defeated', false)
        .limit(1);
    print('First active boss: $response3');
    
  } catch (e) {
    print('Error: $e');
  }
}