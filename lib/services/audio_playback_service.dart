import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:async';

class AudioPlaybackService {
  static final AudioPlaybackService _instance =
      AudioPlaybackService._internal();

  factory AudioPlaybackService() {
    return _instance;
  }

  AudioPlaybackService._internal();

  late AudioPlayer _audioPlayer;
  bool _isInitialized = false;
  StreamSubscription? _playerStateSubscription;

  bool get isInitialized => _isInitialized;

  /// 初始化音频播放服务
  Future<void> initialize() async {
    try {
      if (_isInitialized) return;

      _audioPlayer = AudioPlayer();

      // 一次性监听播放状态，处理播放完成事件
      _playerStateSubscription =
          _audioPlayer.playerStateStream.listen((playerState) {
        if (playerState.processingState == ProcessingState.completed) {
          debugPrint('[AudioPlayback] 播放已完成，自动停止');
          // 播放完成后自动停止并重置
          _audioPlayer.stop();
        }
      });

      _isInitialized = true;
      debugPrint('[AudioPlayback] 服务初始化成功');
    } catch (e) {
      debugPrint('[AudioPlayback] 初始化失败: $e');
      _isInitialized = false;
    }
  }

  /// 播放音频文件
  Future<void> playAudio(String filePath) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      debugPrint('[AudioPlayback] 开始播放: $filePath');
      await _audioPlayer.setFilePath(filePath);
      await _audioPlayer.play();
      debugPrint('[AudioPlayback] 播放开始');
    } catch (e) {
      debugPrint('[AudioPlayback] 播放失败: $e');
      rethrow;
    }
  }

  /// 暂停播放
  Future<void> pauseAudio() async {
    try {
      if (!_isInitialized) return;

      await _audioPlayer.pause();
      debugPrint('[AudioPlayback] 暂停');
    } catch (e) {
      debugPrint('[AudioPlayback] 暂停失败: $e');
    }
  }

  /// 继续播放
  Future<void> resumeAudio() async {
    try {
      if (!_isInitialized) return;

      await _audioPlayer.play();
      debugPrint('[AudioPlayback] 继续播放');
    } catch (e) {
      debugPrint('[AudioPlayback] 继续失败: $e');
    }
  }

  /// 停止播放
  Future<void> stopAudio() async {
    try {
      if (!_isInitialized) return;

      await _audioPlayer.stop();
      debugPrint('[AudioPlayback] 停止');
    } catch (e) {
      debugPrint('[AudioPlayback] 停止失败: $e');
    }
  }

  /// 跳转到指定位置
  Future<void> seek(Duration position) async {
    try {
      if (!_isInitialized) return;

      await _audioPlayer.seek(position);
      debugPrint('[AudioPlayback] 跳转到 ${position.inSeconds}s');
    } catch (e) {
      debugPrint('[AudioPlayback] 跳转失败: $e');
    }
  }

  /// 获取当前播放位置流
  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  /// 获取总时长流
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;

  /// 获取播放状态流
  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;

  /// 获取当前播放位置
  Duration get currentPosition => _audioPlayer.position;

  /// 获取总时长
  Duration get duration => _audioPlayer.duration ?? Duration.zero;

  /// 检查是否正在播放
  bool get isPlaying => _audioPlayer.playing;

  /// 释放资源
  Future<void> dispose() async {
    try {
      if (_isInitialized) {
        _playerStateSubscription?.cancel();
        await _audioPlayer.dispose();
        _isInitialized = false;
        debugPrint('[AudioPlayback] 服务已释放');
      }
    } catch (e) {
      debugPrint('[AudioPlayback] 释放失败: $e');
    }
  }
}
