import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';

class SecurityService {
  // セキュリティ設定キー
  static const String _biometricEnabledKey = 'security_biometric_enabled';
  static const String _pinCodeKey = 'security_pin_code';
  static const String _lastAuthTimeKey = 'security_last_auth_time';
  static const String _failedAttemptsKey = 'security_failed_attempts';
  static const String _lockoutTimeKey = 'security_lockout_time';
  static const String _sessionTokenKey = 'security_session_token';
  
  // セキュリティ設定
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 15);
  static const Duration _sessionTimeout = Duration(minutes: 30);
  static const int _minPinLength = 6;
  
  // 暗号化ソルト（本番環境では環境変数から取得）
  static const String _salt = 'HabitRaid2025SecureSalt';
  
  // セッション管理
  static String? _currentSessionToken;
  static DateTime? _lastActivityTime;
  
  // 初期化
  static Future<void> initialize() async {
    // セッション復元
    await _restoreSession();
    
    // アクティビティ監視の開始
    _startActivityMonitoring();
  }
  
  // データの暗号化
  static String encryptData(String plainText) {
    final bytes = utf8.encode(plainText + _salt);
    final digest = sha256.convert(bytes);
    return base64.encode(digest.bytes);
  }
  
  // パスワードのハッシュ化
  static String hashPassword(String password) {
    final bytes = utf8.encode(password + _salt);
    final digest = sha256.convert(bytes);
    
    // 追加のハッシング（ストレッチング）
    var result = digest;
    for (int i = 0; i < 1000; i++) {
      result = sha256.convert(result.bytes);
    }
    
    return result.toString();
  }
  
  // PINコードの設定
  static Future<bool> setPinCode(String pin) async {
    if (pin.length < _minPinLength) {
      throw SecurityException('PINコードは$_minPinLength桁以上である必要があります');
    }
    
    if (_isWeakPin(pin)) {
      throw SecurityException('より安全なPINコードを設定してください');
    }
    
    final prefs = await SharedPreferences.getInstance();
    final hashedPin = hashPassword(pin);
    await prefs.setString(_pinCodeKey, hashedPin);
    
    return true;
  }
  
  // PINコードの検証
  static Future<bool> verifyPinCode(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    
    // ロックアウトチェック
    if (await _isLockedOut()) {
      throw SecurityException('認証が一時的にロックされています');
    }
    
    final storedPin = prefs.getString(_pinCodeKey);
    if (storedPin == null) return false;
    
    final hashedPin = hashPassword(pin);
    final isValid = storedPin == hashedPin;
    
    if (isValid) {
      await _onAuthenticationSuccess();
    } else {
      await _onAuthenticationFailure();
    }
    
    return isValid;
  }
  
  // 弱いPINコードのチェック
  static bool _isWeakPin(String pin) {
    // 同じ数字の繰り返し
    if (RegExp(r'^(\d)\1+$').hasMatch(pin)) return true;
    
    // 連続した数字
    bool isSequential = true;
    for (int i = 1; i < pin.length; i++) {
      if (int.parse(pin[i]) != int.parse(pin[i - 1]) + 1) {
        isSequential = false;
        break;
      }
    }
    if (isSequential) return true;
    
    // 逆順の連続
    bool isReverseSequential = true;
    for (int i = 1; i < pin.length; i++) {
      if (int.parse(pin[i]) != int.parse(pin[i - 1]) - 1) {
        isReverseSequential = false;
        break;
      }
    }
    if (isReverseSequential) return true;
    
    // よく使われるパターン
    const commonPatterns = [
      '123456', '111111', '123123', '000000',
      '654321', '121212', '123321', '999999',
    ];
    
    return commonPatterns.contains(pin);
  }
  
  // 生体認証の有効化
  static Future<bool> enableBiometric() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_biometricEnabledKey, true);
      return true;
    } catch (e) {
      print('Failed to enable biometric: $e');
      return false;
    }
  }
  
  // 生体認証の無効化
  static Future<bool> disableBiometric() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricEnabledKey, false);
    return true;
  }
  
  // 生体認証が有効かチェック
  static Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricEnabledKey) ?? false;
  }
  
  // 認証成功時の処理
  static Future<void> _onAuthenticationSuccess() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 失敗回数をリセット
    await prefs.setInt(_failedAttemptsKey, 0);
    
    // 最終認証時刻を更新
    await prefs.setString(
      _lastAuthTimeKey,
      DateTime.now().toIso8601String(),
    );
    
    // セッショントークンを生成
    _currentSessionToken = _generateSessionToken();
    await prefs.setString(_sessionTokenKey, _currentSessionToken!);
    
    // アクティビティ時刻を更新
    _lastActivityTime = DateTime.now();
  }
  
  // 認証失敗時の処理
  static Future<void> _onAuthenticationFailure() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 失敗回数を増やす
    final currentAttempts = prefs.getInt(_failedAttemptsKey) ?? 0;
    await prefs.setInt(_failedAttemptsKey, currentAttempts + 1);
    
    // 最大試行回数を超えた場合はロックアウト
    if (currentAttempts + 1 >= _maxFailedAttempts) {
      await prefs.setString(
        _lockoutTimeKey,
        DateTime.now().add(_lockoutDuration).toIso8601String(),
      );
      throw SecurityException('認証試行回数を超えました。しばらくお待ちください。');
    }
  }
  
  // ロックアウト状態のチェック
  static Future<bool> _isLockedOut() async {
    final prefs = await SharedPreferences.getInstance();
    final lockoutTimeStr = prefs.getString(_lockoutTimeKey);
    
    if (lockoutTimeStr == null) return false;
    
    final lockoutTime = DateTime.parse(lockoutTimeStr);
    if (DateTime.now().isAfter(lockoutTime)) {
      // ロックアウト期間が終了
      await prefs.remove(_lockoutTimeKey);
      await prefs.setInt(_failedAttemptsKey, 0);
      return false;
    }
    
    return true;
  }
  
  // セッショントークンの生成
  static String _generateSessionToken() {
    final random = Random.secure();
    final values = List<int>.generate(32, (i) => random.nextInt(256));
    return base64.encode(values);
  }
  
  // セッションの検証
  static Future<bool> validateSession() async {
    if (_currentSessionToken == null || _lastActivityTime == null) {
      return false;
    }
    
    // セッションタイムアウトチェック
    if (DateTime.now().difference(_lastActivityTime!) > _sessionTimeout) {
      await clearSession();
      return false;
    }
    
    // トークンの検証
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString(_sessionTokenKey);
    
    if (storedToken != _currentSessionToken) {
      await clearSession();
      return false;
    }
    
    // アクティビティ時刻を更新
    _lastActivityTime = DateTime.now();
    
    return true;
  }
  
  // セッションのクリア
  static Future<void> clearSession() async {
    _currentSessionToken = null;
    _lastActivityTime = null;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionTokenKey);
  }
  
  // セッションの復元
  static Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    _currentSessionToken = prefs.getString(_sessionTokenKey);
    
    final lastAuthStr = prefs.getString(_lastAuthTimeKey);
    if (lastAuthStr != null) {
      _lastActivityTime = DateTime.parse(lastAuthStr);
    }
  }
  
  // アクティビティ監視
  static void _startActivityMonitoring() {
    // アプリのライフサイクルイベントをリッスン
    SystemChannels.lifecycle.setMessageHandler((msg) async {
      if (msg == AppLifecycleState.resumed.toString()) {
        // アプリが再開された時にセッション検証
        final isValid = await validateSession();
        if (!isValid) {
          // セッションが無効な場合は再認証を要求
          _requestReAuthentication();
        }
      } else if (msg == AppLifecycleState.paused.toString()) {
        // アプリがバックグラウンドに移行した時刻を記録
        _lastActivityTime = DateTime.now();
      }
      return null;
    });
  }
  
  // 再認証の要求
  static void _requestReAuthentication() {
    // 再認証画面へのナビゲーション
    print('Re-authentication required');
  }
  
  // データのサニタイズ
  static String sanitizeInput(String input) {
    // HTMLタグの除去
    input = input.replaceAll(RegExp(r'<[^>]*>'), '');
    
    // SQLインジェクション対策
    input = input.replaceAll(RegExp(r"[';\"\\]"), '');
    
    // 制御文字の除去
    input = input.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    
    // 空白の正規化
    input = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    
    return input;
  }
  
  // APIキーの安全な保存
  static Future<void> storeApiKey(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    final encryptedValue = encryptData(value);
    await prefs.setString('api_$key', encryptedValue);
  }
  
  // APIキーの取得
  static Future<String?> getApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_$key');
  }
  
  // セキュリティログの記録
  static Future<void> logSecurityEvent({
    required String event,
    required String details,
    String? userId,
  }) async {
    final timestamp = DateTime.now().toIso8601String();
    final logEntry = {
      'timestamp': timestamp,
      'event': event,
      'details': details,
      'user_id': userId ?? supabase.auth.currentUser?.id,
      'device_info': await _getDeviceInfo(),
    };
    
    // Supabaseにログを送信（バックグラウンド処理）
    try {
      await supabase.from('security_logs').insert(logEntry);
    } catch (e) {
      print('Failed to log security event: $e');
    }
  }
  
  // デバイス情報の取得
  static Future<Map<String, String>> _getDeviceInfo() async {
    // プラットフォーム固有のデバイス情報を取得
    return {
      'platform': Platform.operatingSystem,
      'version': Platform.operatingSystemVersion,
      'locale': Platform.localeName,
    };
  }
  
  // すべてのセキュリティ設定をクリア
  static Future<void> clearAllSecuritySettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_biometricEnabledKey);
    await prefs.remove(_pinCodeKey);
    await prefs.remove(_lastAuthTimeKey);
    await prefs.remove(_failedAttemptsKey);
    await prefs.remove(_lockoutTimeKey);
    await prefs.remove(_sessionTokenKey);
    
    _currentSessionToken = null;
    _lastActivityTime = null;
  }
}

// セキュリティ例外
class SecurityException implements Exception {
  final String message;
  
  SecurityException(this.message);
  
  @override
  String toString() => 'SecurityException: $message';
}

import 'dart:io';