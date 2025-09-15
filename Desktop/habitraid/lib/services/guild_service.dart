import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/guild.dart';

class GuildService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Get all guilds
  Future<List<Guild>> getAllGuilds() async {
    try {
      final response = await _supabase
          .from('guilds')
          .select('*')
          .order('member_count', ascending: false);

      return (response as List).map((data) => Guild.fromJson(data)).toList();
    } catch (e) {
      print('Error fetching guilds: $e');
      return [];
    }
  }

  // Get user's guild
  Future<Guild?> getUserGuild() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final memberResponse = await _supabase
          .from('guild_members')
          .select('guild_id')
          .eq('user_id', userId)
          .maybeSingle();

      if (memberResponse == null) return null;

      final guildResponse = await _supabase
          .from('guilds')
          .select('*')
          .eq('id', memberResponse['guild_id'])
          .single();

      return Guild.fromJson(guildResponse);
    } catch (e) {
      print('Error fetching user guild: $e');
      return null;
    }
  }

  // Get guild members
  Future<List<GuildMember>> getGuildMembers(String guildId) async {
    try {
      final response = await _supabase
          .from('guild_members')
          .select('*')
          .eq('guild_id', guildId)
          .order('contribution_points', ascending: false);

      return (response as List).map((data) => GuildMember.fromJson(data)).toList();
    } catch (e) {
      print('Error fetching guild members: $e');
      return [];
    }
  }

  // Create a new guild
  Future<Guild?> createGuild(String name, String description) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        print('Error: User not logged in');
        throw Exception('ログインが必要です');
      }
      
      print('Creating guild for user: $userId');

      // Use the database function to create guild
      final response = await _supabase.rpc('create_guild', params: {
        'p_name': name,
        'p_description': description,
        'p_leader_id': userId,
        'p_is_public': true,
      });
      
      if (response == null) {
        throw Exception('ギルドの作成に失敗しました');
      }
      
      final guildId = response;
      print('Guild created with ID: $guildId');
      
      // Fetch the created guild data
      final guildData = await _supabase
          .from('guilds')
          .select('*')
          .eq('id', guildId)
          .single();
      
      print('Guild creation successful!');
      return Guild.fromJson(guildData);
    } catch (e) {
      print('Error creating guild - Full error details: $e');
      print('Error type: ${e.runtimeType}');
      if (e.toString().contains('violates foreign key constraint')) {
        print('Foreign key constraint error - check if leader_id references auth.users correctly');
      }
      rethrow;
    }
  }

  // Join a guild
  Future<bool> joinGuild(String guildId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ログインが必要です');

      // Check if user is already in a guild
      final existing = await getUserGuild();
      if (existing != null) {
        throw Exception('You are already in a guild');
      }

      // Check if guild has space
      final guildResponse = await _supabase
          .from('guilds')
          .select('member_count, max_members')
          .eq('id', guildId)
          .single();

      if (guildResponse['member_count'] >= guildResponse['max_members']) {
        throw Exception('Guild is full');
      }

      // Add user to guild
      await _supabase.from('guild_members').insert({
        'guild_id': guildId,
        'user_id': userId,
        'role': 'member',
        'joined_at': DateTime.now().toIso8601String(),
      });

      // Update member count
      await _supabase
          .from('guilds')
          .update({'member_count': guildResponse['member_count'] + 1})
          .eq('id', guildId);

      return true;
    } catch (e) {
      print('Error joining guild: $e');
      return false;
    }
  }

  // Leave guild
  Future<bool> leaveGuild() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      // Get user's guild membership
      final memberResponse = await _supabase
          .from('guild_members')
          .select('guild_id, role')
          .eq('user_id', userId)
          .maybeSingle();

      if (memberResponse == null) return false;

      final guildId = memberResponse['guild_id'];
      final role = memberResponse['role'];

      // Remove member from guild
      await _supabase
          .from('guild_members')
          .delete()
          .eq('user_id', userId)
          .eq('guild_id', guildId);

      // Update member count
      final guildResponse = await _supabase
          .from('guilds')
          .select('member_count')
          .eq('id', guildId)
          .single();

      await _supabase
          .from('guilds')
          .update({'member_count': (guildResponse['member_count'] as int) - 1})
          .eq('id', guildId);

      // If leader leaves and no other members, delete guild
      if (role == 'leader') {
        final remainingMembers = await _supabase
            .from('guild_members')
            .select('id')
            .eq('guild_id', guildId);
        
        if ((remainingMembers as List).isEmpty) {
          await _supabase.from('guilds').delete().eq('id', guildId);
        }
      }

      return true;
    } catch (e) {
      print('Error leaving guild: $e');
      return false;
    }
  }

  // Get guild quests
  Future<List<GuildQuest>> getGuildQuests(String guildId) async {
    try {
      final response = await _supabase
          .from('guild_quests')
          .select()
          .eq('guild_id', guildId)
          .eq('status', 'active')
          .order('end_date', ascending: true);

      return (response as List).map((data) => GuildQuest.fromJson(data)).toList();
    } catch (e) {
      print('Error fetching guild quests: $e');
      return [];
    }
  }

  // Update quest progress
  Future<bool> updateQuestProgress(String questId, int progress) async {
    try {
      final questResponse = await _supabase
          .from('guild_quests')
          .select('current_value, target_value')
          .eq('id', questId)
          .single();

      final newValue = questResponse['current_value'] + progress;
      final isCompleted = newValue >= questResponse['target_value'];

      await _supabase.from('guild_quests').update({
        'current_value': newValue,
        'status': isCompleted ? 'completed' : 'active',
      }).eq('id', questId);

      return true;
    } catch (e) {
      print('Error updating quest progress: $e');
      return false;
    }
  }

  // Add contribution points
  Future<bool> addContribution(String guildId, int points) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      final memberResponse = await _supabase
          .from('guild_members')
          .select('contribution_points')
          .eq('user_id', userId)
          .eq('guild_id', guildId)
          .single();

      await _supabase
          .from('guild_members')
          .update({
            'contribution_points': memberResponse['contribution_points'] + points
          })
          .eq('user_id', userId)
          .eq('guild_id', guildId);

      // Also add experience to guild
      final guildResponse = await _supabase
          .from('guilds')
          .select('experience, level')
          .eq('id', guildId)
          .single();

      final newExp = guildResponse['experience'] + points;
      final currentLevel = guildResponse['level'];
      final expForNextLevel = currentLevel * 1000;

      if (newExp >= expForNextLevel) {
        // Level up!
        await _supabase.from('guilds').update({
          'experience': newExp - expForNextLevel,
          'level': currentLevel + 1,
        }).eq('id', guildId);
      } else {
        await _supabase.from('guilds').update({
          'experience': newExp,
        }).eq('id', guildId);
      }

      return true;
    } catch (e) {
      print('Error adding contribution: $e');
      return false;
    }
  }
}