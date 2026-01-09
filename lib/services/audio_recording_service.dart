import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

class AudioRecordingService {
  static final AudioRecordingService _instance =
      AudioRecordingService._internal();

  factory AudioRecordingService() {
    return _instance;
  }

  AudioRecordingService._internal();

  final Record _record = Record();
  String? _currentRecordingPath;
  DateTime? _recordingStartTime;

  Future<bool> hasPermission() async {
    return await _record.hasPermission();
  }

  /// 请求麦克风权限
  Future<bool> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// 检查并请求权限
  Future<bool> checkAndRequestPermission() async {
    try {
      final hasPermission = await this.hasPermission();
      debugPrint('[AudioRecording] 初始权限状态: $hasPermission');

      if (hasPermission) {
        debugPrint('[AudioRecording] 麦克风权限已授予');
        return true;
      }

      // 如果没有权限，请求权限
      debugPrint('[AudioRecording] 请求麦克风权限...');
      final permissionStatus = await Permission.microphone.request();
      debugPrint('[AudioRecording] 权限请求结果: ${permissionStatus.toString()}');

      if (permissionStatus.isDenied) {
        debugPrint('[AudioRecording] 用户拒绝了权限请求');
        return false;
      } else if (permissionStatus.isPermanentlyDenied) {
        debugPrint('[AudioRecording] 权限被永久拒绝，需要在设置中开启');
        return false;
      }

      final granted = permissionStatus.isGranted;
      debugPrint('[AudioRecording] 最终权限状态: $granted');
      return granted;
    } catch (e) {
      debugPrint('[AudioRecording] 权限检查异常: $e');
      return false;
    }
  }

  /// 开始录音
  Future<String?> startRecording() async {
    try {
      // 检查并请求权限
      final hasPermission = await checkAndRequestPermission();
      if (!hasPermission) {
        debugPrint('[AudioRecording] 麦克风权限被拒绝');
        return null;
      }

      // 准备输出文件 - 保存到外部存储（文件管理器可以访问）
      final directory = await getApplicationDocumentsDirectory();

      // 或者使用外部存储
      final externalDir = await getExternalStorageDirectory();
      final baseDir = externalDir ?? directory;

      if (baseDir == null) {
        debugPrint('[AudioRecording] 无法访问存储');
        return null;
      }

      // 创建 ReadCore 文件夹
      final readcoreDir = Directory('${baseDir.path}/ReadCore');
      if (!await readcoreDir.exists()) {
        await readcoreDir.create(recursive: true);
        debugPrint('[AudioRecording] 创建目录: ${readcoreDir.path}');
      }

      final fileName = 'recording_${const Uuid().v4()}.m4a';
      _currentRecordingPath = '${readcoreDir.path}/$fileName';

      debugPrint('[AudioRecording] 文件保存路径: $_currentRecordingPath');

      _recordingStartTime = DateTime.now();

      // 开始录音
      await _record.start(
        path: _currentRecordingPath!,
      );

      debugPrint('[AudioRecording] 录音已启动');
      return _currentRecordingPath;
    } catch (e) {
      debugPrint('[AudioRecording] 启动录音异常: $e');
      return null;
    }
  }

  /// 停止录音
  Future<RecordingResult?> stopRecording() async {
    try {
      final path = await _record.stop();
      if (path == null || _recordingStartTime == null) {
        debugPrint('[AudioRecording] 停止录音失败: 路径为空或开始时间为空');
        return null;
      }

      final duration =
          DateTime.now().difference(_recordingStartTime!).inMilliseconds / 1000;

      debugPrint('[AudioRecording] 录音已停止');
      debugPrint('[AudioRecording] 文件路径: $path');
      debugPrint('[AudioRecording] 录音时长: ${duration.toStringAsFixed(2)}秒');

      // 验证文件是否存在
      final file = File(path);
      if (await file.exists()) {
        final fileSize = await file.length();
        debugPrint('[AudioRecording] 文件大小: $fileSize 字节');
      } else {
        debugPrint('[AudioRecording] 警告：文件不存在!');
      }

      return RecordingResult(
        filePath: path,
        duration: duration,
      );
    } catch (e) {
      debugPrint('[AudioRecording] 停止录音异常: $e');
      return null;
    }
  }

  void dispose() {
    _record.dispose();
  }
}

class RecordingResult {
  final String filePath;
  final double duration;

  RecordingResult({
    required this.filePath,
    required this.duration,
  });
}
