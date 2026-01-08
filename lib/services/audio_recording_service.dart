import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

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

  Future<String?> startRecording() async {
    try {
      // 检查权限
      if (!await hasPermission()) {
        return null;
      }

      // 准备输出文件
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'recording_${const Uuid().v4()}.m4a';
      _currentRecordingPath = '${directory.path}/$fileName';

      _recordingStartTime = DateTime.now();

      // 开始录音
      await _record.start(
        path: _currentRecordingPath!,
      );

      return _currentRecordingPath;
    } catch (e) {
      debugPrint('Error starting recording: $e');
      return null;
    }
  }

  Future<RecordingResult?> stopRecording() async {
    try {
      final path = await _record.stop();
      if (path == null || _recordingStartTime == null) {
        return null;
      }

      final duration =
          DateTime.now().difference(_recordingStartTime!).inMilliseconds / 1000;

      return RecordingResult(
        filePath: path,
        duration: duration,
      );
    } catch (e) {
      debugPrint('Error stopping recording: $e');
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
