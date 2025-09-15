import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _imagePicker = ImagePicker();
  
  File? _imageFile;
  String? _currentAvatarUrl;
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }
  
  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }
  
  Future<void> _loadUserProfile() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // まずプロフィールテーブルから取得を試みる
      final profileResponse = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      
      if (profileResponse != null) {
        setState(() {
          _displayNameController.text = profileResponse['display_name'] ?? '';
          _bioController.text = profileResponse['bio'] ?? '';
          _currentAvatarUrl = profileResponse['avatar_url'];
        });
      } else {
        // プロフィールがない場合はusersテーブルから取得
        final userResponse = await supabase
            .from('users')
            .select()
            .eq('id', userId)
            .maybeSingle();
        
        if (userResponse != null) {
          setState(() {
            _displayNameController.text = userResponse['username'] ?? '';
          });
        }
      }
    } catch (e) {
      debugPrint('プロフィール読み込み: $e');
    }
  }
  
  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('画像選択エラー: $e')),
        );
      }
    }
  }
  
  Future<String?> _uploadAvatar() async {
    if (_imageFile == null) return _currentAvatarUrl;
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      final fileName = 'avatar_${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bytes = await _imageFile!.readAsBytes();
      
      await supabase.storage
          .from('avatars')
          .uploadBinary(fileName, bytes);
      
      final url = supabase.storage
          .from('avatars')
          .getPublicUrl(fileName);
      
      return url;
    } catch (e) {
      debugPrint('アバターアップロードエラー: $e');
      return null;
    }
  }
  
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('ユーザーIDが見つかりません');
      
      // アバターをアップロード
      String? avatarUrl = _currentAvatarUrl;
      if (_imageFile != null) {
        // 簡易的なアバターアップロード（Base64エンコード）
        try {
          final bytes = await _imageFile!.readAsBytes();
          final base64Image = base64Encode(bytes);
          avatarUrl = 'data:image/jpeg;base64,$base64Image';
        } catch (e) {
          debugPrint('画像エンコードエラー: $e');
        }
      }
      
      // プロフィールを保存（エラーハンドリング付き）
      try {
        await supabase.from('profiles').upsert({
          'id': userId,
          'display_name': _displayNameController.text.trim(),
          'bio': _bioController.text.trim(),
          'avatar_url': avatarUrl,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('profilesテーブル保存エラー: $e');
      }
      
      // usersテーブルのusernameも更新
      try {
        await supabase.from('users').update({
          'username': _displayNameController.text.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);
      } catch (e) {
        debugPrint('usersテーブル更新エラー: $e');
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('プロフィールを更新しました'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存エラー: ${e.toString().contains('violates') ? 'プロフィールの保存に失敗しました' : e}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('プロフィール編集'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: Text(
              '保存',
              style: TextStyle(
                color: _isLoading ? Colors.grey : Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // アバター選択
                    Center(
                      child: Stack(
                        children: [
                          _buildAvatar(),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                                onPressed: _pickImage,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // 表示名
                    TextFormField(
                      controller: _displayNameController,
                      decoration: const InputDecoration(
                        labelText: '表示名',
                        hintText: 'あなたのニックネーム',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      maxLength: 20,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(20),
                      ],
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '表示名を入力してください';
                        }
                        if (value.trim().length < 2) {
                          return '2文字以上で入力してください';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // 自己紹介
                    TextFormField(
                      controller: _bioController,
                      decoration: const InputDecoration(
                        labelText: '自己紹介',
                        hintText: 'あなたについて教えてください',
                        prefixIcon: Icon(Icons.edit_note),
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      maxLines: 4,
                      maxLength: 150,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(150),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // プロフィール統計
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'アカウント情報',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildInfoRow(
                              'メールアドレス',
                              supabase.auth.currentUser?.email ?? 'なし',
                              Icons.email_outlined,
                            ),
                            const Divider(),
                            _buildInfoRow(
                              'アカウント作成日',
                              _formatDate(supabase.auth.currentUser?.createdAt),
                              Icons.calendar_today,
                            ),
                            const Divider(),
                            _buildInfoRow(
                              'ユーザーID',
                              _truncateId(supabase.auth.currentUser?.id),
                              Icons.fingerprint,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // 削除ボタン
                    TextButton(
                      onPressed: _showDeleteAccountDialog,
                      child: const Text(
                        'アカウントを削除',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
  
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
  
  String _truncateId(String? id) {
    if (id == null) return 'なし';
    if (id.length <= 12) return id;
    return '${id.substring(0, 8)}...';
  }
  
  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('アカウント削除'),
        content: const Text(
          'アカウントを削除すると、すべてのデータが失われます。\nこの操作は取り消せません。\n\n本当に削除しますか？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              // アカウント削除処理を実装
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('アカウント削除機能は現在準備中です'),
                ),
              );
            },
            child: const Text(
              '削除する',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAvatar() {
    // 選択した新しい画像がある場合
    if (_imageFile != null) {
      return CircleAvatar(
        radius: 60,
        backgroundColor: Colors.grey[300],
        backgroundImage: FileImage(_imageFile!),
      );
    }
    
    // 既存のアバターURLがある場合
    if (_currentAvatarUrl != null && _currentAvatarUrl!.isNotEmpty) {
      if (_currentAvatarUrl!.startsWith('data:image')) {
        // Base64エンコードされた画像
        try {
          final base64String = _currentAvatarUrl!.split(',').last;
          final bytes = base64Decode(base64String);
          return CircleAvatar(
            radius: 60,
            backgroundColor: Colors.grey[300],
            backgroundImage: MemoryImage(Uint8List.fromList(bytes)),
          );
        } catch (e) {
          debugPrint('Base64デコードエラー: $e');
        }
      } else if (_currentAvatarUrl!.startsWith('http')) {
        // URLの画像
        return CircleAvatar(
          radius: 60,
          backgroundColor: Colors.grey[300],
          backgroundImage: NetworkImage(_currentAvatarUrl!),
        );
      }
    }
    
    // デフォルトアイコン
    return CircleAvatar(
      radius: 60,
      backgroundColor: Colors.grey[300],
      child: const Icon(Icons.person, size: 60, color: Colors.grey),
    );
  }
}