import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class BaiduSpeechService {
  static final BaiduSpeechService _instance = BaiduSpeechService._internal();

  factory BaiduSpeechService() {
    return _instance;
  }

  BaiduSpeechService._internal();

  // 百度语音API配置 - 需要用户自己配置
  late String _apiKey;
  late String _secretKey;
  late String _accessToken;

  bool _isInitialized = false;
  bool _isListening = false;
  late Completer<String> _recognitionCompleter;

  // 语言配置
  String _language = 'zh_CN'; // 'zh_CN' | 'en_US' | 'auto'

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get currentLanguage => _language;

  /// 设置语言
  /// 支持: 'zh_CN' (汉语), 'en_US' (英语), 'auto' (自动检测中英混合)
  void setLanguage(String language) {
    if (['zh_CN', 'en_US', 'auto'].contains(language)) {
      _language = language;
      debugPrint('[BaiduSTT] 语言已切换为: $_language');
    } else {
      debugPrint('[BaiduSTT] ⚠️ 不支持的语言: $language，保持当前语言: $_language');
    }
  }

  /// 获取Baidu dev_pid (语言参数)
  int _getDevPid() {
    switch (_language) {
      case 'zh_CN':
        return 1537; // 搜索模型-汉语
      case 'en_US':
        return 1536; // 短语音 - 普通话 + 英文混合
      case 'auto':
        return 1536; // 自动检测 - 普通话 + 英文混合
      default:
        return 1537;
    }
  }

  /// 初始化百度语音服务
  /// 需要用户提供百度API的密钥
  /// 可选参数 [language] 指定识别语言: 'zh_CN' | 'en_US' | 'auto'
  Future<bool> initialize({
    required String apiKey,
    required String secretKey,
    String language = 'auto',
  }) async {
    try {
      debugPrint('[BaiduSTT] 初始化百度语音识别服务...');
      _apiKey = apiKey;
      _secretKey = secretKey;
      setLanguage(language);

      // 获取访问令牌
      final tokenSuccess = await _getAccessToken();
      if (!tokenSuccess) {
        debugPrint('[BaiduSTT] 获取访问令牌失败');
        return false;
      }

      _isInitialized = true;
      debugPrint('[BaiduSTT] 初始化完成 (语言: $_language)');
      return true;
    } catch (e) {
      debugPrint('[BaiduSTT] 初始化异常: $e');
      return false;
    }
  }

  /// 获取访问令牌
  Future<bool> _getAccessToken() async {
    try {
      debugPrint('[BaiduSTT] ============ 令牌获取开始 ============');
      debugPrint('[BaiduSTT] 获取访问令牌...');
      debugPrint(
          '[BaiduSTT] API Key: ${_apiKey.isNotEmpty ? '已设置 (${_apiKey.length} 字符)' : '未设置'}');
      debugPrint(
          '[BaiduSTT] Secret Key: ${_secretKey.isNotEmpty ? '已设置 (${_secretKey.length} 字符)' : '未设置'}');

      final url = Uri.parse(
        'https://aip.baidubce.com/oauth/2.0/token'
        '?grant_type=client_credentials'
        '&client_id=$_apiKey'
        '&client_secret=$_secretKey',
      );

      final response = await http.post(url).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('获取令牌超时 (10秒)');
        },
      );

      debugPrint('[BaiduSTT] HTTP状态码: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data.containsKey('error')) {
          debugPrint('[BaiduSTT] ❌ 令牌获取失败: ${data['error_description']}');
          debugPrint('[BaiduSTT] ============ 令牌获取失败 ============');
          return false;
        }

        _accessToken = data['access_token'] ?? '';
        final expiresIn = data['expires_in'];
        debugPrint('[BaiduSTT] ✅ 获取访问令牌成功');
        debugPrint('[BaiduSTT] 令牌有效期: $expiresIn 秒');
        debugPrint(
            '[BaiduSTT] 令牌: ${_accessToken.isNotEmpty ? '已设置 (${_accessToken.length} 字符)' : '为空'}');
        debugPrint('[BaiduSTT] ============ 令牌获取成功 ============');
        return _accessToken.isNotEmpty;
      } else {
        debugPrint('[BaiduSTT] ❌ 令牌请求失败: HTTP ${response.statusCode}');
        debugPrint('[BaiduSTT] 响应: ${response.body}');
        debugPrint('[BaiduSTT] ============ 令牌获取失败 ============');
        return false;
      }
    } catch (e) {
      debugPrint('[BaiduSTT] ❌ 获取令牌异常: $e');
      debugPrint('[BaiduSTT] 异常类型: ${e.runtimeType}');
      debugPrint('[BaiduSTT] ============ 令牌获取失败 ============');
      return false;
    }
  }

  /// 识别音频文件（从本地文件）
  Future<String> recognizeAudioFile(String filePath) async {
    try {
      debugPrint('[BaiduSTT] 开始识别音频文件: $filePath');

      if (!_isInitialized) {
        debugPrint('[BaiduSTT] 服务未初始化');
        return '';
      }

      // 读取音频文件并获取文件大小
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('[BaiduSTT] 文件不存在: $filePath');
        return '';
      }

      final fileSize = await file.length();
      final audioFile = await _readAudioFile(filePath);
      if (audioFile.isEmpty) {
        debugPrint('[BaiduSTT] 音频文件读取失败');
        return '';
      }

      // 调用百度语音识别API
      final result = await _callBaiduSpeechApi(audioFile, fileSize);
      debugPrint('[BaiduSTT] 识别结果: $result');
      return result;
    } catch (e) {
      debugPrint('[BaiduSTT] 识别异常: $e');
      return '';
    }
  }

  /// 读取音频文件（返回base64编码）
  Future<String> _readAudioFile(String filePath) async {
    try {
      debugPrint('[BaiduSTT] 读取音频文件: $filePath');

      final file = File(filePath);

      // 检查文件是否存在
      if (!await file.exists()) {
        debugPrint('[BaiduSTT] 文件不存在: $filePath');
        return '';
      }

      // 获取文件大小
      final fileSize = await file.length();
      debugPrint('[BaiduSTT] 文件大小: $fileSize 字节');

      if (fileSize == 0) {
        debugPrint('[BaiduSTT] 文件为空');
        return '';
      }

      // 读取文件二进制内容
      final bytes = await file.readAsBytes();
      debugPrint('[BaiduSTT] 读取字节数: ${bytes.length}');

      // 转换为base64编码
      final base64String = base64Encode(bytes);
      debugPrint('[BaiduSTT] Base64编码成功，长度: ${base64String.length}');

      return base64String;
    } catch (e) {
      debugPrint('[BaiduSTT] 读取文件异常: $e');
      return '';
    }
  }

  /// 调用百度语音识别API
  Future<String> _callBaiduSpeechApi(
      String audioBase64, int originalFileSize) async {
    try {
      debugPrint('[BaiduSTT] ============ API调用开始 ============');
      debugPrint('[BaiduSTT] 调用百度语音API...');
      debugPrint('[BaiduSTT] 音频数据长度: ${audioBase64.length} 字符 (Base64)');
      debugPrint('[BaiduSTT] 原始文件大小: $originalFileSize 字节');
      debugPrint('[BaiduSTT] 当前语言设置: $_language');

      final url = Uri.parse(
        'https://vop.baidu.com/server_api',
      );

      debugPrint(
          '[BaiduSTT] 请求配置: 格式=m4a, 采样率=16000Hz, 声道=1(单声道), dev_pid=${_getDevPid()}');
      debugPrint('[BaiduSTT] 访问令牌: ${_accessToken.isNotEmpty ? '已设置' : '未设置'}');

      // 构建请求体 - 使用JSON格式而不是form-urlencoded
      final requestBody = {
        'format': 'm4a',
        'rate': 16000,
        'channel': 1, // 单声道
        'dev_pid': _getDevPid(), // 根据语言设置动态选择
        'speech': audioBase64,
        'len': originalFileSize,
        'cuid': 'flutter_app',
        'token': _accessToken,
      };

      final jsonString = jsonEncode(requestBody);
      final jsonPreview = jsonString.length > 200
          ? '${jsonString.substring(0, 200)}...'
          : jsonString;
      debugPrint('[BaiduSTT] 请求体JSON: $jsonPreview');
      debugPrint('[BaiduSTT] 当前语言: $_language (dev_pid: ${_getDevPid()})');

      final response = await http
          .post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('API调用超时 (15秒)');
        },
      );

      debugPrint('[BaiduSTT] HTTP状态码: ${response.statusCode}');
      debugPrint(
          '[BaiduSTT] 响应体 (前500字符): ${response.body.substring(0, (response.body.length > 500 ? 500 : response.body.length))}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('[BaiduSTT] 解析JSON成功');
        debugPrint('[BaiduSTT] 错误代码: ${data['err_no']}');
        debugPrint('[BaiduSTT] 错误信息: ${data['err_msg']}');

        if (data['err_no'] == 0 && data['result'] != null) {
          var text = data['result'][0];
          debugPrint('[BaiduSTT] ✅ API返回结果 (原始): $text');

          // 后处理结果
          text = _postProcessResult(text);
          debugPrint('[BaiduSTT] ✅ API返回结果 (处理后): $text');
          debugPrint('[BaiduSTT] ============ API调用成功 ============');
          return text;
        } else {
          debugPrint(
              '[BaiduSTT] ❌ API错误: err_no=${data['err_no']}, err_msg=${data['err_msg']}');
          debugPrint('[BaiduSTT] ============ API调用失败 ============');
          return '';
        }
      } else {
        debugPrint('[BaiduSTT] ❌ HTTP请求失败: ${response.statusCode}');
        debugPrint('[BaiduSTT] 响应体: ${response.body}');
        debugPrint('[BaiduSTT] ============ API调用失败 ============');
        return '';
      }
    } catch (e) {
      debugPrint('[BaiduSTT] ❌ API调用异常: $e');
      debugPrint('[BaiduSTT] 异常类型: ${e.runtimeType}');
      debugPrint('[BaiduSTT] ============ API调用失败 ============');
      return '';
    }
  }

  /// 修复英文文本单词间隔问题
  /// 百度STT在某些情况下（特别是英文模式）可能返回没有空格的单词
  /// 使用正则表达式在大小写转换处自动添加空格
  String _fixEnglishSpacing(String text) {
    // 模式1: 小写后面跟大写 (camelCase) -> 转换为带空格
    String result = text.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (match) => '${match.group(1)} ${match.group(2)}',
    );

    // 模式2: 在某些特殊情况下，检查是否是常见英文单词粘连
    // 如果整个字符串是小写且长度较长且没有空格，可能需要分词
    if (result == result.toLowerCase() &&
        !result.contains(' ') &&
        result.length > 10) {
      debugPrint('[BaiduSTT] ⚠️ 检测到可能的无间隔英文文本: $result');
      // 这种情况下，标记一个警告但不做自动分词（可能需要更复杂的NLP）
    }

    if (result != text) {
      debugPrint('[BaiduSTT] 修复英文间隔: "$text" -> "$result"');
    }
    return result;
  }

  /// 后处理识别结果
  /// 根据语言类型应用相应的修复
  String _postProcessResult(String text) {
    if (text.isEmpty) return text;

    // 对英文或混合模式应用间隔修复
    if (_language == 'en_US' || _language == 'auto') {
      text = _fixEnglishSpacing(text);
    }

    return text.trim();
  }

  /// 启动监听（与旧API兼容）
  Future<String> startListening({
    Duration timeout = const Duration(seconds: 61),
  }) async {
    debugPrint('[BaiduSTT] startListening调用 (此方法需要音频文件路径)');
    _isListening = true;
    _recognitionCompleter = Completer<String>();

    try {
      final result = await _recognitionCompleter.future.timeout(timeout);
      return result;
    } on TimeoutException {
      debugPrint('[BaiduSTT] 识别超时');
      _isListening = false;
      return '';
    }
  }

  /// 停止监听（需要在录音完成后调用）
  Future<String> stopListening() async {
    debugPrint('[BaiduSTT] 停止监听');
    _isListening = false;

    if (!_recognitionCompleter.isCompleted) {
      _recognitionCompleter.complete('');
    }

    return await _recognitionCompleter.future;
  }

  /// 取消识别
  Future<void> cancel() async {
    debugPrint('[BaiduSTT] 取消识别');
    _isListening = false;

    if (!_recognitionCompleter.isCompleted) {
      _recognitionCompleter.complete('');
    }
  }

  /// 诊断服务状态
  Future<Map<String, dynamic>> diagnoseService() async {
    try {
      return {
        'initialized': _isInitialized,
        'listening': _isListening,
        'hasToken': _accessToken.isNotEmpty,
        'tokenLength': _accessToken.length,
        'apiKeySet': _apiKey.isNotEmpty,
        'secretKeySet': _secretKey.isNotEmpty,
        'status': _isInitialized ? '就绪' : '未初始化',
        'timestamp': DateTime.now().toString(),
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'status': '诊断失败',
      };
    }
  }
}
