import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;

// サウンドマネージャー
class SoundManager {
  static final SoundManager _instance = SoundManager._internal();
  factory SoundManager() => _instance;
  SoundManager._internal();
  
  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sePlayer = AudioPlayer();
  final Map<String, AudioPlayer> _multiSePlayers = {};
  
  bool _isBgmEnabled = true;
  bool _isSeEnabled = true;
  bool _isHapticEnabled = true;
  double _bgmVolume = 0.7;
  double _seVolume = 0.8;
  
  // BGMトラック
  final Map<String, String> _bgmTracks = {
    'home': 'audio/bgm/home_peaceful.mp3',
    'battle': 'audio/bgm/battle_epic.mp3',
    'raid': 'audio/bgm/raid_intense.mp3',
    'gacha': 'audio/bgm/gacha_exciting.mp3',
    'victory': 'audio/bgm/victory_fanfare.mp3',
    'menu': 'audio/bgm/menu_calm.mp3',
  };
  
  // SEトラック
  final Map<String, String> _seTracks = {
    // UI音
    'tap': 'audio/se/ui_tap.mp3',
    'swipe': 'audio/se/ui_swipe.mp3',
    'open': 'audio/se/ui_open.mp3',
    'close': 'audio/se/ui_close.mp3',
    'error': 'audio/se/ui_error.mp3',
    
    // 習慣完了音
    'task_complete': 'audio/se/task_complete.mp3',
    'task_complete_combo': 'audio/se/task_complete_combo.mp3',
    'level_up': 'audio/se/level_up.mp3',
    'achievement': 'audio/se/achievement.mp3',
    
    // バトル音
    'attack': 'audio/se/battle_attack.mp3',
    'critical': 'audio/se/battle_critical.mp3',
    'damage': 'audio/se/battle_damage.mp3',
    'defeat': 'audio/se/battle_defeat.mp3',
    'special': 'audio/se/battle_special.mp3',
    
    // ガチャ音
    'gacha_roll': 'audio/se/gacha_roll.mp3',
    'gacha_rare': 'audio/se/gacha_rare.mp3',
    'gacha_epic': 'audio/se/gacha_epic.mp3',
    'gacha_legendary': 'audio/se/gacha_legendary.mp3',
    
    // 報酬音
    'coin': 'audio/se/reward_coin.mp3',
    'crystal': 'audio/se/reward_crystal.mp3',
    'item': 'audio/se/reward_item.mp3',
  };
  
  // 初期化
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _isBgmEnabled = prefs.getBool('bgm_enabled') ?? true;
    _isSeEnabled = prefs.getBool('se_enabled') ?? true;
    _isHapticEnabled = prefs.getBool('haptic_enabled') ?? true;
    _bgmVolume = prefs.getDouble('bgm_volume') ?? 0.7;
    _seVolume = prefs.getDouble('se_volume') ?? 0.8;
    
    // オーディオ設定
    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _sePlayer.setReleaseMode(ReleaseMode.release);
  }
  
  // BGM再生
  Future<void> playBGM(String trackName, {bool fadeIn = true}) async {
    if (!_isBgmEnabled) return;
    
    final track = _bgmTracks[trackName];
    if (track == null) return;
    
    try {
      if (fadeIn) {
        await _bgmPlayer.setVolume(0);
        await _bgmPlayer.play(AssetSource(track));
        
        // フェードイン
        for (int i = 0; i <= 10; i++) {
          await Future.delayed(const Duration(milliseconds: 100));
          await _bgmPlayer.setVolume(_bgmVolume * (i / 10));
        }
      } else {
        await _bgmPlayer.setVolume(_bgmVolume);
        await _bgmPlayer.play(AssetSource(track));
      }
    } catch (e) {
      print('BGM再生エラー: $e');
    }
  }
  
  // BGM停止
  Future<void> stopBGM({bool fadeOut = true}) async {
    try {
      if (fadeOut) {
        // フェードアウト
        for (int i = 10; i >= 0; i--) {
          await Future.delayed(const Duration(milliseconds: 100));
          await _bgmPlayer.setVolume(_bgmVolume * (i / 10));
        }
      }
      await _bgmPlayer.stop();
    } catch (e) {
      print('BGM停止エラー: $e');
    }
  }
  
  // BGMクロスフェード
  Future<void> crossfadeBGM(String newTrack, {Duration duration = const Duration(seconds: 2)}) async {
    if (!_isBgmEnabled) return;
    
    final track = _bgmTracks[newTrack];
    if (track == null) return;
    
    try {
      final tempPlayer = AudioPlayer();
      await tempPlayer.setReleaseMode(ReleaseMode.loop);
      await tempPlayer.setVolume(0);
      await tempPlayer.play(AssetSource(track));
      
      // クロスフェード
      final steps = 20;
      final stepDuration = duration.inMilliseconds ~/ steps;
      
      for (int i = 0; i <= steps; i++) {
        await Future.delayed(Duration(milliseconds: stepDuration));
        await _bgmPlayer.setVolume(_bgmVolume * (1 - i / steps));
        await tempPlayer.setVolume(_bgmVolume * (i / steps));
      }
      
      await _bgmPlayer.stop();
      _bgmPlayer.dispose();
      
      // プレイヤーを入れ替え
      // 注意: 実際の実装では適切なプレイヤー管理が必要
    } catch (e) {
      print('クロスフェードエラー: $e');
    }
  }
  
  // SE再生
  Future<void> playSE(String soundName, {double? volume}) async {
    if (!_isSeEnabled) return;
    
    final track = _seTracks[soundName];
    if (track == null) return;
    
    try {
      final player = AudioPlayer();
      await player.setVolume(volume ?? _seVolume);
      await player.play(AssetSource(track));
      await player.setReleaseMode(ReleaseMode.release);
      
      // マルチSE対応
      final playerId = DateTime.now().millisecondsSinceEpoch.toString();
      _multiSePlayers[playerId] = player;
      
      // 再生終了後にクリーンアップ
      player.onPlayerComplete.listen((_) {
        player.dispose();
        _multiSePlayers.remove(playerId);
      });
    } catch (e) {
      print('SE再生エラー: $e');
    }
  }
  
  // 連続SE再生（コンボ用）
  Future<void> playComboSE(int comboCount) async {
    if (!_isSeEnabled) return;
    
    // コンボ数に応じてピッチを上げる
    final pitch = 1.0 + (comboCount - 1) * 0.1;
    final volume = _seVolume * (1 + (comboCount - 1) * 0.05);
    
    await playSE('task_complete_combo', volume: math.min(1.0, volume));
    
    // 10コンボごとに特別な音
    if (comboCount % 10 == 0) {
      await playSE('achievement');
    }
  }
  
  // ランダムSE再生
  Future<void> playRandomSE(List<String> soundNames) async {
    if (soundNames.isEmpty) return;
    final randomIndex = DateTime.now().millisecondsSinceEpoch % soundNames.length;
    await playSE(soundNames[randomIndex]);
  }
  
  // 振動フィードバック
  Future<void> playHaptic(HapticType type) async {
    if (!_isHapticEnabled) return;
    
    switch (type) {
      case HapticType.light:
        await HapticFeedback.lightImpact();
        break;
      case HapticType.medium:
        await HapticFeedback.mediumImpact();
        break;
      case HapticType.heavy:
        await HapticFeedback.heavyImpact();
        break;
      case HapticType.selection:
        await HapticFeedback.selectionClick();
        break;
      case HapticType.success:
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.lightImpact();
        break;
      case HapticType.error:
        await HapticFeedback.vibrate();
        break;
    }
  }
  
  // 複合エフェクト
  Future<void> playCompoundEffect(CompoundEffect effect) async {
    switch (effect) {
      case CompoundEffect.taskComplete:
        await Future.wait([
          playSE('task_complete'),
          playHaptic(HapticType.success),
        ]);
        break;
        
      case CompoundEffect.levelUp:
        await Future.wait([
          playSE('level_up'),
          playHaptic(HapticType.heavy),
        ]);
        // 追加エフェクト
        await Future.delayed(const Duration(milliseconds: 200));
        await playSE('achievement');
        break;
        
      case CompoundEffect.gachaLegendary:
        await playSE('gacha_roll');
        await Future.delayed(const Duration(milliseconds: 500));
        await playSE('gacha_legendary');
        await playHaptic(HapticType.heavy);
        break;
        
      case CompoundEffect.battleVictory:
        await stopBGM(fadeOut: true);
        await playBGM('victory', fadeIn: false);
        await playSE('defeat');
        await playHaptic(HapticType.success);
        break;
    }
  }
  
  // 設定変更
  Future<void> setBGMEnabled(bool enabled) async {
    _isBgmEnabled = enabled;
    if (!enabled) {
      await stopBGM();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('bgm_enabled', enabled);
  }
  
  Future<void> setSEEnabled(bool enabled) async {
    _isSeEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('se_enabled', enabled);
  }
  
  Future<void> setHapticEnabled(bool enabled) async {
    _isHapticEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('haptic_enabled', enabled);
  }
  
  Future<void> setBGMVolume(double volume) async {
    _bgmVolume = volume.clamp(0.0, 1.0);
    await _bgmPlayer.setVolume(_bgmVolume);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('bgm_volume', _bgmVolume);
  }
  
  Future<void> setSEVolume(double volume) async {
    _seVolume = volume.clamp(0.0, 1.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('se_volume', _seVolume);
  }
  
  // クリーンアップ
  void dispose() {
    _bgmPlayer.dispose();
    _sePlayer.dispose();
    for (final player in _multiSePlayers.values) {
      player.dispose();
    }
    _multiSePlayers.clear();
  }
  
  // ゲッター
  bool get isBGMEnabled => _isBgmEnabled;
  bool get isSEEnabled => _isSeEnabled;
  bool get isHapticEnabled => _isHapticEnabled;
  double get bgmVolume => _bgmVolume;
  double get seVolume => _seVolume;
}

// 振動タイプ
enum HapticType {
  light,
  medium,
  heavy,
  selection,
  success,
  error,
}

// 複合エフェクト
enum CompoundEffect {
  taskComplete,
  levelUp,
  gachaLegendary,
  battleVictory,
}

// シングルトンインスタンス
final soundManager = SoundManager();