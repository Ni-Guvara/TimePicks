import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/record_model.dart';
import 'database_service.dart';
import 'audio_recording_service.dart';
import 'baidu_speech_service.dart';

class RecordService {
  static final RecordService _instance = RecordService._internal();

  factory RecordService() {
    return _instance;
  }

  RecordService._internal();

  final _databaseService = DatabaseService();
  final _audioRecordingService = AudioRecordingService();
  final _baiduSpeechService = BaiduSpeechService();

  String? _currentRecordingId;

  /// 初始化服务 (需要提供百度API密钥)
  Future<void> initialize({
    String? apiKey,
    String? secretKey,
    String language = 'auto',
  }) async {
    if (apiKey != null && secretKey != null) {
      await _baiduSpeechService.initialize(
        apiKey: apiKey,
        secretKey: secretKey,
        language: language,
      );
    }
  }

  /// 设置语音识别语言
  void setRecognitionLanguage(String language) {
    _baiduSpeechService.setLanguage(language);
    debugPrint('[RecordService] 语言已切换为: $language');
  }

  /// 获取当前语音识别语言
  String get recognitionLanguage => _baiduSpeechService.currentLanguage;

  /// 开始录音
  Future<bool> startRecording() async {
    try {
      final audioPath = await _audioRecordingService.startRecording();
      if (audioPath == null) {
        debugPrint('[RecordService] 启动录音失败');
        return false;
      }

      debugPrint('[RecordService] 录音已启动: $audioPath');
      _currentRecordingId = const Uuid().v4();
      return true;
    } catch (e) {
      debugPrint('[RecordService] 启动录音异常: $e');
      return false;
    }
  }

  /// 结束录音并转文字
  Future<RecordModel?> stopRecordingAndTranscribe() async {
    try {
      debugPrint('[RecordService] 停止录音并转文字...');

      final recordingResult = await _audioRecordingService.stopRecording();
      debugPrint(
          '[RecordService] 录音结果: ${recordingResult?.filePath}, 时长: ${recordingResult?.duration}s');

      if (recordingResult == null || _currentRecordingId == null) {
        debugPrint('[RecordService] 录音结果为空或ID为空');
        return null;
      }

      // 使用百度语音识别录音文件
      debugPrint('[RecordService] 开始语音识别...');
      final text = await _baiduSpeechService.recognizeAudioFile(
        recordingResult.filePath,
      );
      debugPrint('[RecordService] 识别文本: "$text" (长度: ${text.length})');

      if (text.isEmpty) {
        debugPrint('[RecordService] 语音识别失败：未获取到文本');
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
      debugPrint('[RecordService] 保存记录到数据库...');
      await _databaseService.insertRecord(record);
      debugPrint('[RecordService] 记录已保存: ${record.id}');

      _currentRecordingId = null;
      return record;
    } catch (e) {
      debugPrint('[RecordService] 错误: $e');
      return null;
    }
  }

  /// 获取所有记录
  Future<List<RecordModel>> getAllRecords() async {
    return await _databaseService.getAllRecords();
  }

  /// 更新记录
  Future<void> updateRecord(RecordModel record) async {
    final updatedRecord = record.copyWith(updatedAt: DateTime.now());
    await _databaseService.updateRecord(updatedRecord);
  }

  /// 删除记录
  Future<void> deleteRecord(String id) async {
    await _databaseService.deleteRecord(id);
  }

  /// 搜索记录
  Future<List<RecordModel>> searchRecords(String query) async {
    return await _databaseService.searchRecords(query);
  }

  /// 获取统计信息
  Future<Map<String, dynamic>> getStatistics() async {
    return await _databaseService.getStatistics();
  }

  /// 取消录音
  Future<void> cancelRecording() async {
    await _audioRecordingService.stopRecording();
    _currentRecordingId = null;
  }

  /// 诊断方法：检查STT服务可用性
  Future<Map<String, dynamic>> diagnoseSpeechToText() async {
    final diagnostics = <String, dynamic>{};

    try {
      debugPrint('[Diagnostic] 开始诊断百度语音识别服务...');

      // 获取详细诊断信息
      final diagnosis = await _baiduSpeechService.diagnoseService();
      diagnostics.addAll(diagnosis);
      debugPrint('[Diagnostic] 诊断完成: $diagnosis');

      diagnostics['status'] = 'OK';
    } catch (e) {
      debugPrint('[Diagnostic] 诊断出错: $e');
      diagnostics['status'] = 'ERROR';
      diagnostics['error'] = e.toString();
    }

    return diagnostics;
  }

  /// 清理资源
  void dispose() {
    _audioRecordingService.dispose();
  }
}
