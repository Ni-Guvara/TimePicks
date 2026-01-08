import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/record_model.dart';
import 'database_service.dart';
import 'audio_recording_service.dart';
import 'speech_to_text_service.dart';

class RecordService {
  static final RecordService _instance = RecordService._internal();

  factory RecordService() {
    return _instance;
  }

  RecordService._internal();

  final _databaseService = DatabaseService();
  final _audioRecordingService = AudioRecordingService();
  final _speechToTextService = SpeechToTextService();

  String? _currentRecordingId;

  // 初始化服务
  Future<void> initialize() async {
    await _speechToTextService.initialize();
  }

  // 开始录音
  Future<bool> startRecording() async {
    try {
      final audioPath = await _audioRecordingService.startRecording();
      if (audioPath == null) {
        debugPrint('Failed to start recording');
        return false;
      }

      _currentRecordingId = const Uuid().v4();
      return true;
    } catch (e) {
      debugPrint('Error in startRecording: $e');
      return false;
    }
  }

  // 结束录音并转文字
  Future<RecordModel?> stopRecordingAndTranscribe() async {
    try {
      final recordingResult = await _audioRecordingService.stopRecording();
      if (recordingResult == null || _currentRecordingId == null) {
        return null;
      }

      // 进行语音识别
      final text = await _speechToTextService.startListening();

      if (text.isEmpty) {
        debugPrint('No speech recognized');
        return null;
      }

      // 创建记录
      final record = RecordModel(
        id: _currentRecordingId!,
        text: text,
        audioPath: recordingResult.filePath,
        createdAt: DateTime.now(),
        duration: recordingResult.duration,
      );

      // 保存到数据库
      await _databaseService.insertRecord(record);

      _currentRecordingId = null;
      return record;
    } catch (e) {
      debugPrint('Error in stopRecordingAndTranscribe: $e');
      return null;
    }
  }

  // 获取所有记录
  Future<List<RecordModel>> getAllRecords() async {
    return await _databaseService.getAllRecords();
  }

  // 更新记录
  Future<void> updateRecord(RecordModel record) async {
    final updatedRecord = record.copyWith(updatedAt: DateTime.now());
    await _databaseService.updateRecord(updatedRecord);
  }

  // 删除记录
  Future<void> deleteRecord(String id) async {
    await _databaseService.deleteRecord(id);
  }

  // 搜索记录
  Future<List<RecordModel>> searchRecords(String query) async {
    return await _databaseService.searchRecords(query);
  }

  // 获取统计信息
  Future<Map<String, dynamic>> getStatistics() async {
    return await _databaseService.getStatistics();
  }

  void dispose() {
    _audioRecordingService.dispose();
  }
}
