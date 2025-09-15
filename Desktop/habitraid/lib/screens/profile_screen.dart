import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../main.dart';
import 'profile_edit_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profileData;
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }
  
  Future<void> _loadProfileData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // プロフィール情報を取得（エラーを個別にハンドリング）
      try {
        final profileResponse = await supabase
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();
        
        if (profileResponse != null) {
          setState(() {
            _profileData = profileResponse;
          });
        }
      } catch (e) {
        // profilesテーブルが存在しない場合は無視
        debugPrint('プロフィール取得スキップ: $e');
      }
      
      // ユーザー統計情報を取得
      try {
        final userResponse = await supabase
            .from('users')
            .select()
            .eq('id', userId)
            .maybeSingle();
        
        if (userResponse != null) {
          setState(() {
            _userData = userResponse;
          });
        }
      } catch (e) {
        debugPrint('ユーザーデータ取得エラー: $e');
      }
    } catch (e) {
      debugPrint('データ読み込みエラー: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('プロフィール'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileEditScreen(),
                ),
              );
              if (result == true) {
                _loadProfileData();
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfileData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // プロフィールヘッダー
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withOpacity(0.7),
                          ],
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          // アバター
                          _buildAvatar(context),
                          const SizedBox(height: 16),
                          // 名前
                          Text(
                            _profileData?['display_name'] ??
                                _userData?['username'] ??
                                'ユーザー',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // 自己紹介
                          if (_profileData?['bio'] != null &&
                              _profileData!['bio'].isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                _profileData!['bio'],
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                    
                    // 統計情報
                    Container(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ステータス',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          // レベル
                          _buildStatCard(
                            icon: Icons.star,
                            label: 'レベル',
                            value: '${_userData?['level'] ?? 1}',
                            color: Colors.amber,
                          ),
                          const SizedBox(height: 12),
                          
                          // 総ポイント
                          _buildStatCard(
                            icon: Icons.emoji_events,
                            label: '総ポイント',
                            value: '${_userData?['total_points'] ?? 0}',
                            color: Colors.orange,
                          ),
                          const SizedBox(height: 12),
                          
                          // 経験値
                          _buildStatCard(
                            icon: Icons.trending_up,
                            label: '経験値',
                            value: '${_userData?['experience_points'] ?? 0}',
                            color: Colors.green,
                          ),
                          const SizedBox(height: 12),
                          
                          // 連続記録
                          _buildStatCard(
                            icon: Icons.local_fire_department,
                            label: '現在の連続記録',
                            value: '${_userData?['current_streak'] ?? 0}日',
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          
                          // 最高連続記録
                          _buildStatCard(
                            icon: Icons.workspace_premium,
                            label: '最高連続記録',
                            value: '${_userData?['longest_streak'] ?? 0}日',
                            color: Colors.purple,
                          ),
                          const SizedBox(height: 12),
                          
                          // 完了率
                          _buildStatCard(
                            icon: Icons.check_circle,
                            label: '習慣達成率',
                            value: '${(((_userData?['completion_rate'] ?? 0) as num) * 100).toStringAsFixed(1)}%',
                            color: Colors.blue,
                          ),
                          
                          const SizedBox(height: 30),
                          
                          // アカウント情報
                          const Text(
                            'アカウント情報',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          _buildInfoRow(
                            'メールアドレス',
                            supabase.auth.currentUser?.email ?? 'なし',
                            Icons.email,
                          ),
                          const Divider(),
                          _buildInfoRow(
                            'アカウント作成日',
                            _formatDate(supabase.auth.currentUser?.createdAt),
                            Icons.calendar_today,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
  
  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatDate(String? dateString) {
    if (dateString == null) return 'なし';
    try {
      final date = DateTime.parse(dateString);
      return '${date.year}年${date.month}月${date.day}日';
    } catch (e) {
      return dateString;
    }
  }
  
  Widget _buildAvatar(BuildContext context) {
    if (_profileData?['avatar_url'] != null && 
        _profileData!['avatar_url'].toString().isNotEmpty) {
      final avatarUrl = _profileData!['avatar_url'].toString();
      
      if (avatarUrl.startsWith('data:image')) {
        // Base64エンコードされた画像
        try {
          final base64String = avatarUrl.split(',').last;
          final bytes = base64Decode(base64String);
          return CircleAvatar(
            radius: 60,
            backgroundColor: Colors.white,
            backgroundImage: MemoryImage(Uint8List.fromList(bytes)),
          );
        } catch (e) {
          debugPrint('Base64デコードエラー: $e');
        }
      } else if (avatarUrl.startsWith('http')) {
        // URLの画像
        return CircleAvatar(
          radius: 60,
          backgroundColor: Colors.white,
          backgroundImage: NetworkImage(avatarUrl),
        );
      }
    }
    
    // デフォルトアイコン
    return CircleAvatar(
      radius: 60,
      backgroundColor: Colors.white,
      child: Icon(
        Icons.person,
        size: 60,
        color: Theme.of(context).primaryColor,
      ),
    );
  }
}