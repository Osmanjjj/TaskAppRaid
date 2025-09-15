import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'dart:io' show InternetAddress, SocketException;
// import 'package:google_sign_in/google_sign_in.dart'; // 一時的にコメントアウト
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../main.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUp = false;

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    
    try {
      final response = await supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      if (response.user == null) {
        throw Exception('ログインに失敗しました');
      }
    } on AuthException catch (error) {
      if (mounted) {
        String message = 'ログインエラーが発生しました';
        if (error.message.contains('Invalid login credentials')) {
          message = 'メールアドレスまたはパスワードが正しくありません。';
        } else if (error.message.contains('Email not confirmed')) {
          message = 'メール認証が完了していません。メールを確認してください。';
        } else {
          message = error.message;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('予期しないエラー: ${error.toString()}'),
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

  Future<void> _signInWithGoogle() async {
    // Google Sign-In 一時的に無効化（Firebase SDKとの競合回避）
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Googleログインは現在準備中です'),
          backgroundColor: Colors.orange,
        ),
      );
    }
    return;
    
    /* コメントアウト - Firebase SDK更新後に復活予定
    setState(() => _isLoading = true);
    
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS 
          ? 'YOUR_IOS_CLIENT_ID.apps.googleusercontent.com'
          : null,
        serverClientId: 'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com',
      );
      
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Googleサインインがキャンセルされました');
      }
      
      final googleAuth = await googleUser.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken;
      
      if (accessToken == null || idToken == null) {
        throw Exception('Google認証トークンの取得に失敗しました');
      }
      
      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Googleログインエラー: ${error.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
    */
  }
  
  Future<void> _signInWithApple() async {
    setState(() => _isLoading = true);
    
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      
      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: credential.identityToken!,
        nonce: credential.authorizationCode,
      );
      
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Appleログインエラー: ${error.toString()}'),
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
  
  Future<void> _signInAsGuest() async {
    setState(() => _isLoading = true);
    
    try {
      // ゲスト用の一時的なメールアドレスとパスワードを生成
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final guestEmail = 'guest_$timestamp@habitraid.app';
      final guestPassword = 'Guest_Pass_$timestamp';
      
      // ゲストアカウントを作成
      final response = await supabase.auth.signUp(
        email: guestEmail,
        password: guestPassword,
        data: {
          'username': 'ゲストユーザー$timestamp',
          'is_guest': true,
        },
      );
      
      if (response.user == null) {
        throw Exception('ゲストアカウントの作成に失敗しました');
      }
      
      // 作成後すぐにログイン
      await supabase.auth.signInWithPassword(
        email: guestEmail,
        password: guestPassword,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ゲストとしてログインしました。データは保存されません。'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ゲストログインエラー: ${error.toString()}'),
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

  Future<void> _signUp() async {
    setState(() => _isLoading = true);
    
    try {
      // ネットワーク接続を確認
      try {
        final result = await InternetAddress.lookup('supabase.co');
        if (result.isEmpty || result[0].rawAddress.isEmpty) {
          throw Exception('インターネット接続がありません');
        }
      } on SocketException {
        throw Exception('ネットワーク接続を確認してください');
      }
      
      print('サインアップ開始: ${_emailController.text.trim()}');
      
      final response = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {
          'username': _usernameController.text.trim(),
        },
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('接続がタイムアウトしました。再度お試しください。');
        },
      );
      
      print('サインアップレスポンス: ${response.user?.id}');
      
      if (response.user == null) {
        throw Exception('アカウント作成に失敗しました');
      }
      
      // ユーザー作成後、usersテーブルにレコードが作成されるまで少し待つ
      await Future.delayed(const Duration(seconds: 2));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('アカウントを作成しました！メールを確認してください。'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on AuthException catch (error) {
      print('AuthException: ${error.message}');
      print('AuthException StatusCode: ${error.statusCode}');
      if (mounted) {
        String message = 'エラーが発生しました';
        if (error.message.contains('Email not confirmed')) {
          message = 'メール認証が必要です。送信されたメールを確認してください。';
        } else if (error.message.contains('User already registered')) {
          message = 'このメールアドレスは既に登録されています。';
        } else if (error.message.contains('Password')) {
          message = 'パスワードは6文字以上で設定してください。';
        } else if (error.message.contains('Database error saving new user')) {
          message = 'ユーザー情報の保存に失敗しました。再度お試しください。';
        } else {
          message = error.message;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error, stackTrace) {
      print('エラー詳細: $error');
      print('スタックトレース: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('予期しないエラー: ${error.toString()}'),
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
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              color: Colors.grey[800],
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'HabitRaid',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '習慣でレイドボスを倒せ！',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    if (_isSignUp)
                      TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: 'ユーザー名',
                          labelStyle: TextStyle(color: Colors.grey[400]),
                          filled: true,
                          fillColor: Colors.grey[700],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    if (_isSignUp) const SizedBox(height: 16),
                    
                    TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'メールアドレス',
                        labelStyle: TextStyle(color: Colors.grey[400]),
                        filled: true,
                        fillColor: Colors.grey[700],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _passwordController,
                      decoration: InputDecoration(
                        labelText: 'パスワード',
                        labelStyle: TextStyle(color: Colors.grey[400]),
                        filled: true,
                        fillColor: Colors.grey[700],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading 
                          ? null 
                          : (_isSignUp ? _signUp : _signIn),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[600],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              _isSignUp ? 'アカウント作成' : 'ログイン',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isSignUp = !_isSignUp;
                        });
                      },
                      child: Text(
                        _isSignUp 
                          ? 'すでにアカウントをお持ちの方' 
                          : 'アカウントを作成する',
                        style: TextStyle(
                          color: Colors.blue[400],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    const Text(
                      'または',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    
                    // Googleサインイン
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _signInWithGoogle,
                        icon: const Icon(Icons.g_mobiledata, color: Colors.white),
                        label: const Text(
                          'Googleでログイン',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey[600]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Appleサインイン（iOSのみ）
                    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _isLoading ? null : _signInWithApple,
                          icon: const Icon(Icons.apple, color: Colors.white),
                          label: const Text(
                            'Appleでログイン',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey[600]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) const SizedBox(height: 12),
                    
                    // ゲストログイン
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: TextButton(
                        onPressed: _isLoading ? null : _signInAsGuest,
                        child: const Text(
                          'ゲストとして始める',
                          style: TextStyle(
                            color: Colors.grey,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}