import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://balvsjizjdqemriufqog.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJhbHZzaml6amRxZW1yaXVmcW9nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MDQxOTIsImV4cCI6MjA2OTk4MDE5Mn0.IFplJAMY-lN-t5w7H5kc0Zf27d3RtKSwvFMdQA1uJsA',
  );

  final supabase = Supabase.instance.client;
  
  try {
    // Check if guilds table exists
    print('Checking guilds table...');
    final response = await supabase
        .from('guilds')
        .select()
        .limit(1);
    
    print('Guilds table exists! Response: $response');
    
    // Check if user is authenticated
    final user = supabase.auth.currentUser;
    if (user != null) {
      print('Current user: ${user.id}');
      
      // Try to create a test guild
      print('Creating test guild...');
      final createResponse = await supabase
          .from('guilds')
          .insert({
            'name': 'Test Guild ${DateTime.now().millisecondsSinceEpoch}',
            'description': 'This is a test guild',
            'leader_id': user.id,
            'member_count': 1,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      
      print('Guild created successfully: $createResponse');
    } else {
      print('No user logged in');
    }
  } catch (e) {
    print('Error: $e');
    
    // If table doesn't exist, provide SQL to create it
    if (e.toString().contains('relation') && e.toString().contains('does not exist')) {
      print('\nTable does not exist. Please run the following SQL in Supabase dashboard:');
      print('''
-- Create guilds table
CREATE TABLE IF NOT EXISTS guilds (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    icon_url TEXT,
    leader_id UUID REFERENCES auth.users(id),
    max_members INTEGER DEFAULT 30,
    member_count INTEGER DEFAULT 1,
    level INTEGER DEFAULT 1,
    experience INTEGER DEFAULT 0,
    is_public BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create guild_members table
CREATE TABLE IF NOT EXISTS guild_members (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    guild_id UUID REFERENCES guilds(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id),
    role VARCHAR(50) DEFAULT 'member',
    contribution_points INTEGER DEFAULT 0,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(guild_id, user_id)
);

-- Create guild_quests table
CREATE TABLE IF NOT EXISTS guild_quests (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    guild_id UUID REFERENCES guilds(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    target_type VARCHAR(50) NOT NULL,
    target_value INTEGER NOT NULL,
    current_value INTEGER DEFAULT 0,
    rewards JSONB,
    start_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    end_date TIMESTAMP WITH TIME ZONE NOT NULL,
    status VARCHAR(50) DEFAULT 'active',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
      ''');
    }
  }
  
  print('Test complete');
}