import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Get current user
  User? get currentUser => _supabase.auth.currentUser;
  
  // Auth state stream
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
  
  // Sign up with email
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      // 1. Create auth user
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
      );
      
      if (authResponse.user != null) {
        // 2. Create user profile
        await _supabase.from('user_profiles').insert({
          'id': authResponse.user!.id,
          'username': username,
          'level': 1,
          'total_experience': 0,
          'current_bp': 0,
          'max_bp': 100,
        });
        
        // 3. Initialize user crystals
        await _supabase.from('crystals').insert({
          'user_id': authResponse.user!.id,
          'blue_crystals': 10, // Welcome bonus
          'green_crystals': 0,
          'gold_crystals': 0,
          'rainbow_crystals': 0,
        });
      }
      
      return authResponse;
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }
  
  // Sign in with email
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }
  
  // Sign in with Google
  Future<AuthResponse> signInWithGoogle() async {
    try {
      return await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.supabase.habitraid://login-callback',
      );
    } catch (e) {
      throw Exception('Google sign in failed: $e');
    }
  }
  
  // Sign in with Apple
  Future<AuthResponse> signInWithApple() async {
    try {
      return await _supabase.auth.signInWithOAuth(
        OAuthProvider.apple,
        redirectTo: 'io.supabase.habitraid://login-callback',
      );
    } catch (e) {
      throw Exception('Apple sign in failed: $e');
    }
  }
  
  // Guest login
  Future<AuthResponse> signInAsGuest() async {
    try {
      return await _supabase.auth.signInAnonymously();
    } catch (e) {
      throw Exception('Guest login failed: $e');
    }
  }
  
  // Convert guest to permanent account
  Future<void> convertGuestAccount({
    required String email,
    required String password,
  }) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(
          email: email,
          password: password,
        ),
      );
    } catch (e) {
      throw Exception('Account conversion failed: $e');
    }
  }
  
  // Sign out
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }
  
  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.supabase.habitraid://reset-password',
      );
    } catch (e) {
      throw Exception('Password reset failed: $e');
    }
  }
  
  // Get user profile
  Future<UserProfile?> getUserProfile(String userId) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select()
          .eq('id', userId)
          .single();
      
      return UserProfile.fromJson(response);
    } catch (e) {
      return null;
    }
  }
  
  // Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? username,
    String? avatarUrl,
    String? bio,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (username != null) updates['username'] = username;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
      if (bio != null) updates['bio'] = bio;
      
      await _supabase
          .from('user_profiles')
          .update(updates)
          .eq('id', userId);
    } catch (e) {
      throw Exception('Profile update failed: $e');
    }
  }
  
  // Check username availability
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select('id')
          .eq('username', username);
      
      return response.isEmpty;
    } catch (e) {
      return false;
    }
  }
}