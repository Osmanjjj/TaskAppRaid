import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PerformanceHelper {
  // デバウンス処理
  static Map<String, Timer?> _debounceTimers = {};
  
  static void debounce({
    required String id,
    required Duration delay,
    required VoidCallback action,
  }) {
    _debounceTimers[id]?.cancel();
    _debounceTimers[id] = Timer(delay, action);
  }
  
  // スロットル処理
  static Map<String, bool> _throttleActive = {};
  
  static void throttle({
    required String id,
    required Duration delay,
    required VoidCallback action,
  }) {
    if (_throttleActive[id] == true) return;
    
    _throttleActive[id] = true;
    action();
    
    Future.delayed(delay, () {
      _throttleActive[id] = false;
    });
  }
  
  // メモリキャッシュ
  static final Map<String, CacheEntry> _memoryCache = {};
  
  static T? getFromCache<T>(String key) {
    final entry = _memoryCache[key];
    if (entry == null) return null;
    
    if (entry.expireTime.isBefore(DateTime.now())) {
      _memoryCache.remove(key);
      return null;
    }
    
    return entry.value as T?;
  }
  
  static void saveToCache<T>({
    required String key,
    required T value,
    Duration ttl = const Duration(minutes: 5),
  }) {
    _memoryCache[key] = CacheEntry(
      value: value,
      expireTime: DateTime.now().add(ttl),
    );
  }
  
  static void clearCache() {
    _memoryCache.clear();
  }
  
  // 画像キャッシュ管理
  static void precacheImages(BuildContext context, List<String> imageUrls) {
    for (final url in imageUrls) {
      precacheImage(NetworkImage(url), context);
    }
  }
  
  // リスト最適化
  static Widget buildOptimizedList<T>({
    required List<T> items,
    required Widget Function(T item, int index) itemBuilder,
    ScrollController? controller,
    EdgeInsets? padding,
    bool shrinkWrap = false,
  }) {
    if (items.isEmpty) {
      return const Center(
        child: Text('データがありません'),
      );
    }
    
    return ListView.builder(
      controller: controller,
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(items[index], index),
      // パフォーマンス最適化
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      cacheExtent: 100,
    );
  }
  
  // 遅延ローディング
  static Future<T> lazyLoad<T>({
    required Future<T> Function() loader,
    required String cacheKey,
    Duration cacheTtl = const Duration(minutes: 5),
  }) async {
    // キャッシュから取得
    final cached = getFromCache<T>(cacheKey);
    if (cached != null) return cached;
    
    // 新規ロード
    final result = await loader();
    
    // キャッシュに保存
    saveToCache(key: cacheKey, value: result, ttl: cacheTtl);
    
    return result;
  }
  
  // バッチ処理
  static Future<List<T>> processBatch<T>({
    required List<T> items,
    required Future<T> Function(T item) processor,
    int batchSize = 10,
  }) async {
    final results = <T>[];
    
    for (int i = 0; i < items.length; i += batchSize) {
      final end = (i + batchSize > items.length) ? items.length : i + batchSize;
      final batch = items.sublist(i, end);
      
      final batchResults = await Future.wait(
        batch.map((item) => processor(item)),
      );
      
      results.addAll(batchResults);
      
      // UIの応答性を保つため、少し待機
      await Future.delayed(const Duration(milliseconds: 10));
    }
    
    return results;
  }
}

class CacheEntry {
  final dynamic value;
  final DateTime expireTime;
  
  CacheEntry({
    required this.value,
    required this.expireTime,
  });
}

// パフォーマンス監視
class PerformanceMonitor {
  static final Map<String, Stopwatch> _stopwatches = {};
  static final Map<String, List<int>> _measurements = {};
  
  static void startMeasure(String label) {
    _stopwatches[label] = Stopwatch()..start();
  }
  
  static void endMeasure(String label) {
    final stopwatch = _stopwatches[label];
    if (stopwatch == null) return;
    
    stopwatch.stop();
    
    _measurements[label] ??= [];
    _measurements[label]!.add(stopwatch.elapsedMilliseconds);
    
    if (kDebugMode) {
      print('⏱️ $label: ${stopwatch.elapsedMilliseconds}ms');
    }
    
    _stopwatches.remove(label);
  }
  
  static Map<String, dynamic> getStats(String label) {
    final measures = _measurements[label];
    if (measures == null || measures.isEmpty) {
      return {'average': 0, 'min': 0, 'max': 0, 'count': 0};
    }
    
    final sorted = List<int>.from(measures)..sort();
    final sum = sorted.reduce((a, b) => a + b);
    
    return {
      'average': sum / sorted.length,
      'min': sorted.first,
      'max': sorted.last,
      'count': sorted.length,
    };
  }
  
  static void clearMeasurements([String? label]) {
    if (label != null) {
      _measurements.remove(label);
    } else {
      _measurements.clear();
    }
  }
}

// 最適化されたStatefulWidget
abstract class OptimizedStatefulWidget extends StatefulWidget {
  const OptimizedStatefulWidget({super.key});
  
  @override
  State<OptimizedStatefulWidget> createState();
}

abstract class OptimizedState<T extends OptimizedStatefulWidget> extends State<T> {
  final Map<String, dynamic> _cache = {};
  final Map<String, Timer?> _timers = {};
  
  @override
  void dispose() {
    // タイマーのクリーンアップ
    for (final timer in _timers.values) {
      timer?.cancel();
    }
    _timers.clear();
    _cache.clear();
    super.dispose();
  }
  
  // キャッシュ付きビルド
  Widget buildCached({
    required String key,
    required Widget Function() builder,
  }) {
    return _cache.putIfAbsent(key, builder) as Widget;
  }
  
  // デバウンス付きsetState
  void setStateDebounced({
    required String id,
    Duration delay = const Duration(milliseconds: 300),
  }) {
    _timers[id]?.cancel();
    _timers[id] = Timer(delay, () {
      if (mounted) setState(() {});
    });
  }
  
  // 条件付きsetState
  void setStateIf(bool condition) {
    if (condition && mounted) {
      setState(() {});
    }
  }
}

// 最適化された画像ウィジェット
class OptimizedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  
  const OptimizedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });
  
  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return errorWidget ?? 
        Container(
          width: width,
          height: height,
          color: Colors.grey[300],
          child: const Icon(Icons.image_not_supported),
        );
    }
    
    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        
        return placeholder ??
          Container(
            width: width,
            height: height,
            color: Colors.grey[200],
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ??
          Container(
            width: width,
            height: height,
            color: Colors.grey[300],
            child: const Icon(Icons.error_outline),
          );
      },
      // メモリキャッシュ設定
      cacheWidth: width?.toInt(),
      cacheHeight: height?.toInt(),
    );
  }
}

// 遅延レンダリングウィジェット
class LazyWidget extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Widget? placeholder;
  
  const LazyWidget({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 100),
    this.placeholder,
  });
  
  @override
  State<LazyWidget> createState() => _LazyWidgetState();
}

class _LazyWidgetState extends State<LazyWidget> {
  bool _isLoaded = false;
  
  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) {
        setState(() => _isLoaded = true);
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) {
      return widget.placeholder ?? const SizedBox.shrink();
    }
    return widget.child;
  }
}