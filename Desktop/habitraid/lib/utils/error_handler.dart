import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHandler {
  static final Map<String, List<ErrorLog>> _errorLogs = {};
  static const int _maxLogsPerType = 50;
  
  // エラータイプの定義
  static const String networkError = 'NETWORK_ERROR';
  static const String authError = 'AUTH_ERROR';
  static const String databaseError = 'DATABASE_ERROR';
  static const String validationError = 'VALIDATION_ERROR';
  static const String unknownError = 'UNKNOWN_ERROR';
  
  // エラーハンドリング
  static Future<T?> handleAsync<T>({
    required Future<T> Function() operation,
    required BuildContext context,
    String? customMessage,
    bool showSnackbar = true,
    VoidCallback? onError,
  }) async {
    try {
      return await operation();
    } catch (error, stackTrace) {
      _logError(error, stackTrace);
      
      if (showSnackbar && context.mounted) {
        _showErrorSnackbar(
          context,
          customMessage ?? _getErrorMessage(error),
        );
      }
      
      onError?.call();
      
      if (kDebugMode) {
        print('❌ Error: $error');
        print('Stack trace: $stackTrace');
      }
      
      return null;
    }
  }
  
  // 同期的なエラーハンドリング
  static T? handleSync<T>({
    required T Function() operation,
    required BuildContext context,
    String? customMessage,
    bool showSnackbar = true,
    VoidCallback? onError,
  }) {
    try {
      return operation();
    } catch (error, stackTrace) {
      _logError(error, stackTrace);
      
      if (showSnackbar && context.mounted) {
        _showErrorSnackbar(
          context,
          customMessage ?? _getErrorMessage(error),
        );
      }
      
      onError?.call();
      
      if (kDebugMode) {
        print('❌ Error: $error');
        print('Stack trace: $stackTrace');
      }
      
      return null;
    }
  }
  
  // エラータイプを判定
  static String _getErrorType(dynamic error) {
    if (error is SocketException || error is HttpException) {
      return networkError;
    } else if (error is AuthException) {
      return authError;
    } else if (error is PostgrestException) {
      return databaseError;
    } else if (error is FormatException || error is TypeError) {
      return validationError;
    } else {
      return unknownError;
    }
  }
  
  // ユーザーフレンドリーなエラーメッセージを生成
  static String _getErrorMessage(dynamic error) {
    final errorType = _getErrorType(error);
    
    switch (errorType) {
      case networkError:
        return 'ネットワークエラーが発生しました。接続を確認してください。';
      case authError:
        if (error.message?.contains('Invalid login') ?? false) {
          return 'メールアドレスまたはパスワードが正しくありません。';
        } else if (error.message?.contains('User already registered') ?? false) {
          return 'このメールアドレスは既に登録されています。';
        }
        return '認証エラーが発生しました。再度ログインしてください。';
      case databaseError:
        if (error.code == '23505') {
          return 'このデータは既に存在します。';
        } else if (error.code == '23503') {
          return '関連データが見つかりません。';
        }
        return 'データベースエラーが発生しました。';
      case validationError:
        return '入力データが正しくありません。';
      default:
        return 'エラーが発生しました。もう一度お試しください。';
    }
  }
  
  // エラーログを記録
  static void _logError(dynamic error, StackTrace stackTrace) {
    final errorType = _getErrorType(error);
    final log = ErrorLog(
      error: error.toString(),
      stackTrace: stackTrace.toString(),
      timestamp: DateTime.now(),
      type: errorType,
    );
    
    _errorLogs[errorType] ??= [];
    _errorLogs[errorType]!.add(log);
    
    // 最大ログ数を超えたら古いものを削除
    if (_errorLogs[errorType]!.length > _maxLogsPerType) {
      _errorLogs[errorType]!.removeAt(0);
    }
  }
  
  // エラースナックバーを表示
  static void _showErrorSnackbar(BuildContext context, String message) {
    if (!context.mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: '閉じる',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }
  
  // エラーログを取得
  static List<ErrorLog> getErrorLogs([String? type]) {
    if (type != null) {
      return _errorLogs[type] ?? [];
    }
    
    final allLogs = <ErrorLog>[];
    for (final logs in _errorLogs.values) {
      allLogs.addAll(logs);
    }
    allLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return allLogs;
  }
  
  // エラーログをクリア
  static void clearErrorLogs([String? type]) {
    if (type != null) {
      _errorLogs[type]?.clear();
    } else {
      _errorLogs.clear();
    }
  }
  
  // エラーレポートを生成
  static String generateErrorReport() {
    final buffer = StringBuffer();
    buffer.writeln('=== Error Report ===');
    buffer.writeln('Generated: ${DateTime.now()}');
    buffer.writeln('');
    
    for (final entry in _errorLogs.entries) {
      buffer.writeln('[${entry.key}]');
      for (final log in entry.value) {
        buffer.writeln('  ${log.timestamp}: ${log.error}');
      }
      buffer.writeln('');
    }
    
    return buffer.toString();
  }
}

// エラーログモデル
class ErrorLog {
  final String error;
  final String stackTrace;
  final DateTime timestamp;
  final String type;
  
  ErrorLog({
    required this.error,
    required this.stackTrace,
    required this.timestamp,
    required this.type,
  });
}

// グローバルエラーハンドラー
class GlobalErrorHandler extends StatefulWidget {
  final Widget child;
  
  const GlobalErrorHandler({
    super.key,
    required this.child,
  });
  
  @override
  State<GlobalErrorHandler> createState() => _GlobalErrorHandlerState();
}

class _GlobalErrorHandlerState extends State<GlobalErrorHandler> {
  @override
  void initState() {
    super.initState();
    
    // Flutterエラーをキャッチ
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      ErrorHandler._logError(
        details.exception,
        details.stack ?? StackTrace.current,
      );
      
      if (kDebugMode) {
        print('Flutter Error: ${details.exception}');
        print('Stack: ${details.stack}');
      }
    };
    
    // 非同期エラーをキャッチ
    PlatformDispatcher.instance.onError = (error, stack) {
      ErrorHandler._logError(error, stack);
      
      if (kDebugMode) {
        print('Platform Error: $error');
        print('Stack: $stack');
      }
      
      return true;
    };
  }
  
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

// エラー境界ウィジェット
class ErrorBoundary extends StatelessWidget {
  final Widget child;
  final Widget Function(dynamic error)? errorBuilder;
  
  const ErrorBoundary({
    super.key,
    required this.child,
    this.errorBuilder,
  });
  
  @override
  Widget build(BuildContext context) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return errorBuilder?.call(details.exception) ?? 
        _DefaultErrorWidget(error: details.exception);
    };
    
    return child;
  }
}

// デフォルトエラーウィジェット
class _DefaultErrorWidget extends StatelessWidget {
  final dynamic error;
  
  const _DefaultErrorWidget({
    required this.error,
  });
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[400],
              ),
              const SizedBox(height: 16),
              const Text(
                'エラーが発生しました',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                kDebugMode ? error.toString() : 'アプリの再起動をお試しください',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // アプリを再起動または前の画面に戻る
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                child: const Text('戻る'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// リトライ可能な操作ウィジェット
class RetryableOperation extends StatefulWidget {
  final Future<void> Function() operation;
  final Widget Function(bool isLoading, VoidCallback retry) builder;
  final int maxRetries;
  final Duration retryDelay;
  
  const RetryableOperation({
    super.key,
    required this.operation,
    required this.builder,
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 2),
  });
  
  @override
  State<RetryableOperation> createState() => _RetryableOperationState();
}

class _RetryableOperationState extends State<RetryableOperation> {
  bool _isLoading = false;
  int _retryCount = 0;
  
  @override
  void initState() {
    super.initState();
    _execute();
  }
  
  Future<void> _execute() async {
    setState(() => _isLoading = true);
    
    try {
      await widget.operation();
      _retryCount = 0;
    } catch (error) {
      if (_retryCount < widget.maxRetries) {
        _retryCount++;
        await Future.delayed(widget.retryDelay);
        _execute();
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        rethrow;
      }
    }
    
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return widget.builder(_isLoading, _execute);
  }
}