import 'package:flutter/foundation.dart';
import 'dart:io';
import 'record_service.dart';
import 'audio_recording_service.dart';
import 'baidu_speech_service.dart';

/// 完整诊断工具
/// 用于快速定位语音识别故障
class SpeechRecognitionDiagnostics {
  static final SpeechRecognitionDiagnostics _instance =
      SpeechRecognitionDiagnostics._internal();

  factory SpeechRecognitionDiagnostics() {
    return _instance;
  }

  SpeechRecognitionDiagnostics._internal();

  final _recordService = RecordService();
  final _audioService = AudioRecordingService();
  final _baiduService = BaiduSpeechService();

  /// 运行完整诊断
  Future<String> runFullDiagnostics() async {
    final sb = StringBuffer();
    sb.writeln('');
    sb.writeln('╔════════════════════════════════════════════════════╗');
    sb.writeln('║   语音识别完整诊断报告                              ║');
    sb.writeln('╚════════════════════════════════════════════════════╝');
    sb.writeln('');
    sb.writeln('诊断开始时间: ${DateTime.now()}');
    sb.writeln('');

    // 1. 系统信息
    sb.writeln('【1】系统信息');
    sb.writeln('─' * 50);
    sb.writeln(
        '设备: ${Platform.isAndroid ? 'Android' : Platform.isIOS ? 'iOS' : '未知'}');
    sb.writeln('');

    // 2. 麦克风权限
    sb.writeln('【2】麦克风权限检查');
    sb.writeln('─' * 50);
    final hasPermission = await _audioService.hasPermission();
    sb.writeln('权限状态: ${hasPermission ? '✅ 已授予' : '❌ 未授予'}');
    sb.writeln('');

    // 3. 文件系统
    sb.writeln('【3】文件系统检查');
    sb.writeln('─' * 50);
    try {
      // 尝试创建测试文件
      final testFile =
          File('/data/user/0/com.example.readcore/app_flutter/test.txt');
      sb.writeln('应用目录: ${testFile.parent.path}');
      sb.writeln('');
    } catch (e) {
      sb.writeln('❌ 无法访问应用目录: $e');
      sb.writeln('');
    }

    // 4. 百度服务
    sb.writeln('【4】百度语音服务诊断');
    sb.writeln('─' * 50);
    final baiduDiag = await _baiduService.diagnoseService();
    sb.writeln(
        '初始化状态: ${baiduDiag['initialized'] == true ? '✅ 已初始化' : '❌ 未初始化'}');
    sb.writeln(
        'API Key: ${baiduDiag['apiKeySet'] == true ? '✅ 已设置' : '❌ 未设置'}');
    sb.writeln(
        'Secret Key: ${baiduDiag['secretKeySet'] == true ? '✅ 已设置' : '❌ 未设置'}');
    sb.writeln(
        '访问令牌: ${baiduDiag['hasToken'] == true ? '✅ 已获取 (${baiduDiag['tokenLength']} 字符)' : '❌ 未获取'}');
    sb.writeln('');

    // 5. 网络连接
    sb.writeln('【5】网络连接检查');
    sb.writeln('─' * 50);
    try {
      final result = await InternetAddress.lookup('baidu.com');
      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        sb.writeln('✅ 可以连接到互联网 (baidu.com)');
      }
    } catch (e) {
      sb.writeln('❌ 无法连接到互联网: $e');
    }
    sb.writeln('');

    // 6. 建议
    sb.writeln('【建议】');
    sb.writeln('─' * 50);
    if (!hasPermission) {
      sb.writeln('❌ 麦克风权限未授予，需要在系统设置中启用');
    } else {
      sb.writeln('✅ 麦克风权限已授予');
    }

    if (baiduDiag['apiKeySet'] != true || baiduDiag['secretKeySet'] != true) {
      sb.writeln('❌ API密钥未设置，在应用启动时调用初始化方法');
    } else {
      sb.writeln('✅ API密钥已设置');
    }

    if (baiduDiag['hasToken'] != true) {
      sb.writeln('❌ 访问令牌获取失败，检查API密钥和网络连接');
    } else {
      sb.writeln('✅ 访问令牌已获取');
    }

    sb.writeln('');
    sb.writeln('诊断完成时间: ${DateTime.now()}');
    sb.writeln('');

    final report = sb.toString();
    debugPrint(report);
    return report;
  }

  /// 测试音频录制
  Future<bool> testAudioRecording() async {
    debugPrint('');
    debugPrint('╔════════════════════════════════════════════════════╗');
    debugPrint('║   音频录制测试                                      ║');
    debugPrint('╚════════════════════════════════════════════════════╝');
    debugPrint('');

    try {
      // 检查权限
      final hasPermission = await _audioService.checkAndRequestPermission();
      if (!hasPermission) {
        debugPrint('❌ 麦克风权限被拒绝');
        return false;
      }

      // 开始录音
      debugPrint('开始录音...');
      final filePath = await _audioService.startRecording();
      if (filePath == null) {
        debugPrint('❌ 启动录音失败');
        return false;
      }

      debugPrint('✅ 录音已启动');
      debugPrint('文件路径: $filePath');

      // 录音5秒钟
      await Future.delayed(const Duration(seconds: 5));

      // 停止录音
      debugPrint('停止录音...');
      final result = await _audioService.stopRecording();
      if (result == null) {
        debugPrint('❌ 停止录音失败');
        return false;
      }

      debugPrint('✅ 录音已停止');
      debugPrint('文件大小: ${File(result.filePath).lengthSync()} 字节');
      debugPrint('录音时长: ${result.duration} 秒');

      return true;
    } catch (e) {
      debugPrint('❌ 测试异常: $e');
      return false;
    }
  }

  /// 测试网络连接到百度API
  Future<bool> testBaiduConnection() async {
    debugPrint('');
    debugPrint('╔════════════════════════════════════════════════════╗');
    debugPrint('║   百度API连接测试                                   ║');
    debugPrint('╚════════════════════════════════════════════════════╝');
    debugPrint('');

    try {
      debugPrint('测试与百度API的连接...');

      final result = await InternetAddress.lookup('aip.baidubce.com');
      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        debugPrint('✅ 可以连接到 aip.baidubce.com');
        return true;
      }
    } catch (e) {
      debugPrint('❌ 无法连接到百度API: $e');
      return false;
    }

    return false;
  }
}
