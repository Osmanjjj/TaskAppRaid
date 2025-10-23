import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'profile_edit_screen.dart';
import 'subscription_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _user = supabase.auth.currentUser;
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  
  // 設定値
  bool _pushNotifications = true;
  bool _soundEffects = true;
  bool _hapticFeedback = true;
  String _language = 'ja';
  String _theme = 'auto';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadSettings();
  }

  Future<void> _loadUserData() async {
    try {
      final response = await supabase
          .from('users')
          .select()
          .eq('id', _user!.id)
          .single();
      
      setState(() {
        _userData = response;
        _isLoading = false;
      });
    } catch (e) {
      print('ユーザーデータ取得エラー: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSettings() async {
    // TODO: 設定をローカルストレージまたはSupabaseから読み込み
  }

  Future<void> _saveSettings() async {
    // TODO: 設定を保存
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ログアウト'),
        content: const Text('本当にログアウトしますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('ログアウト'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await supabase.auth.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('設定'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // プロフィールセクション
                  _buildProfileSection(),
                  const SizedBox(height: 20),
                  
                  // 通知設定
                  _buildNotificationSection(),
                  const SizedBox(height: 20),
                  
                  // アプリ設定
                  _buildAppSettingsSection(),
                  const SizedBox(height: 20),
                  
                  // サブスクリプション
                  _buildSubscriptionSection(),
                  const SizedBox(height: 20),
                  
                  // サポート
                  _buildSupportSection(),
                  const SizedBox(height: 20),
                  
                  // アカウント
                  _buildAccountSection(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileSection() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              radius: 30,
              backgroundColor: Colors.purple,
              child: Text(
                (_userData?['username'] ?? 'U')[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              _userData?['username'] ?? 'ユーザー',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              'レベル ${_userData?['level'] ?? 1}',
              style: const TextStyle(fontSize: 14),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileEditScreen(),
                ),
              );
              if (result == true) {
                _loadUserData();
              }
            },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  '総ポイント',
                  '${_userData?['total_points'] ?? 0}',
                  Icons.star,
                  Colors.amber,
                ),
                _buildStatItem(
                  '達成率',
                  '${(((_userData?['completion_rate'] ?? 0) as num) * 100).toStringAsFixed(0)}%',
                  Icons.check_circle,
                  Colors.green,
                ),
                _buildStatItem(
                  '連続日数',
                  '${_userData?['current_streak'] ?? 0}',
                  Icons.local_fire_department,
                  Colors.orange,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationSection() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '通知設定',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('プッシュ通知'),
            subtitle: const Text('リマインダーや重要な通知を受け取る'),
            value: _pushNotifications,
            activeColor: Colors.purple,
            onChanged: (value) {
              setState(() {
                _pushNotifications = value;
              });
              _saveSettings();
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            title: const Text('通知時刻'),
            subtitle: const Text('09:00, 20:00'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: 通知時刻設定画面を開く
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppSettingsSection() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'アプリ設定',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          ListTile(
            title: const Text('テーマ'),
            subtitle: Text(_getThemeText()),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showThemeDialog();
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            title: const Text('言語'),
            subtitle: Text(_getLanguageText()),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showLanguageDialog();
            },
          ),
          const Divider(height: 1, indent: 16),
          SwitchListTile(
            title: const Text('効果音'),
            subtitle: const Text('ガチャやレベルアップ時の効果音'),
            value: _soundEffects,
            activeColor: Colors.purple,
            onChanged: (value) {
              setState(() {
                _soundEffects = value;
              });
              _saveSettings();
            },
          ),
          const Divider(height: 1, indent: 16),
          SwitchListTile(
            title: const Text('触覚フィードバック'),
            subtitle: const Text('タップ時の振動'),
            value: _hapticFeedback,
            activeColor: Colors.purple,
            onChanged: (value) {
              setState(() {
                _hapticFeedback = value;
              });
              _saveSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionSection() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'サブスクリプション',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.diamond,
                color: Colors.purple,
              ),
            ),
            title: const Text('HabitRaid Pro'),
            subtitle: const Text('広告非表示・結晶2倍・レイド報酬2倍'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.purple,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '月額650円',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SubscriptionScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSupportSection() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'サポート',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('ヘルプセンター'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: ヘルプセンターを開く
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('お問い合わせ'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: お問い合わせ画面を開く
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('このアプリについて'),
            subtitle: const Text('バージョン 1.0.0'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showAboutDialog();
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('利用規約'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: 利用規約を開く
            },
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('プライバシーポリシー'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // TODO: プライバシーポリシーを開く
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection() {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'アカウント',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'ログアウト',
              style: TextStyle(color: Colors.red),
            ),
            onTap: _signOut,
          ),
          const Divider(height: 1, indent: 16),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'アカウント削除',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('すべてのデータが削除されます'),
            onTap: () {
              _showDeleteAccountDialog();
            },
          ),
        ],
      ),
    );
  }

  String _getThemeText() {
    switch (_theme) {
      case 'light':
        return 'ライト';
      case 'dark':
        return 'ダーク';
      case 'auto':
        return '自動（システム設定に従う）';
      default:
        return '自動';
    }
  }

  String _getLanguageText() {
    switch (_language) {
      case 'ja':
        return '日本語';
      case 'en':
        return 'English';
      default:
        return '日本語';
    }
  }

  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('テーマ選択'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: const Text('ライト'),
              value: 'light',
              groupValue: _theme,
              onChanged: (value) {
                setState(() {
                  _theme = value!;
                });
                Navigator.pop(context);
                _saveSettings();
              },
            ),
            RadioListTile(
              title: const Text('ダーク'),
              value: 'dark',
              groupValue: _theme,
              onChanged: (value) {
                setState(() {
                  _theme = value!;
                });
                Navigator.pop(context);
                _saveSettings();
              },
            ),
            RadioListTile(
              title: const Text('自動'),
              value: 'auto',
              groupValue: _theme,
              onChanged: (value) {
                setState(() {
                  _theme = value!;
                });
                Navigator.pop(context);
                _saveSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('言語選択'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: const Text('日本語'),
              value: 'ja',
              groupValue: _language,
              onChanged: (value) {
                setState(() {
                  _language = value!;
                });
                Navigator.pop(context);
                _saveSettings();
              },
            ),
            RadioListTile(
              title: const Text('English'),
              value: 'en',
              groupValue: _language,
              onChanged: (value) {
                setState(() {
                  _language = value!;
                });
                Navigator.pop(context);
                _saveSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'HabitRaid',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.purple,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.sports_esports,
          color: Colors.white,
          size: 30,
        ),
      ),
      children: const [
        Text('習慣形成×RPGアプリ'),
        SizedBox(height: 8),
        Text('習慣達成をゲーム化し、楽しく継続できるようサポートします。'),
      ],
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('アカウント削除'),
        content: const Text(
          'アカウントを削除すると、すべてのデータが完全に削除され、復元できません。本当に削除しますか？',
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              // TODO: アカウント削除処理
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('削除する'),
          ),
        ],
      ),
    );
  }
}