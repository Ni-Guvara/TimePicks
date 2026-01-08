import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechToTextService {
  static final SpeechToTextService _instance = SpeechToTextService._internal();

  factory SpeechToTextService() {
    return _instance;
  }

  SpeechToTextService._internal();

  final _speechToText = stt.SpeechToText();
  String _lastWords = '';

  bool get isListening => _speechToText.isListening;

  Future<bool> initialize() async {
    try {
      final available = await _speechToText.initialize(
        onError: (error) => debugPrint('Error: ${error.errorMsg}'),
        onStatus: (status) => debugPrint('Status: $status'),
      );
      return available;
    } catch (e) {
      debugPrint('Error initializing speech to text: $e');
      return false;
    }
  }

  Future<String> startListening() async {
    try {
      if (!_speechToText.isAvailable) {
        await initialize();
      }

      _lastWords = '';

      await _speechToText.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          debugPrint('Recognized: $_lastWords');
        },
        localeId: 'zh_CN', // 中文简体
      );

      return 'Listening...';
    } catch (e) {
      debugPrint('Error starting listening: $e');
      return '';
    }
  }

  Future<String> stopListening() async {
    try {
      await _speechToText.stop();
      return _lastWords;
    } catch (e) {
      debugPrint('Error stopping listening: $e');
      return '';
    }
  }

  void cancel() {
    _speechToText.cancel();
  }

  // 支持的语言列表
  Future<List<String>> getSupportedLanguages() async {
    try {
      final locales = await _speechToText.locales();
      return locales.map((locale) => locale.localeId).toList();
    } catch (e) {
      debugPrint('Error getting supported languages: $e');
      return [];
    }
  }
}
