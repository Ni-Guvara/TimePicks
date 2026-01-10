import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/record_service.dart';
import '../utils/format_utils.dart';

class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  late RecordService _recordService;
  bool _isRecording = false;
  bool _isProcessing = false;
  DateTime? _recordingStartTime;
  String _recordedText = '';
  String _statusMessage = '';
  static const int _maxRecordingDuration = 60; // 最大录音时长60秒

  @override
  void initState() {
    super.initState();
    _recordService = context.read<RecordService>();
  }

  Future<void> _startRecording() async {
    try {
      // 按下开始录音时给一个轻微震动反馈
      HapticFeedback.lightImpact();

      setState(() {
        _isRecording = true;
        _recordingStartTime = DateTime.now();
        _statusMessage = '正在录音...';
        _recordedText = '';
      });

      final success = await _recordService.startRecording();
      if (!success) {
        _showErrorMessage('无法启动录音，请检查麦克风权限');
        setState(() => _isRecording = false);
      }
    } catch (e) {
      _showErrorMessage('启动录音失败: $e');
      setState(() => _isRecording = false);
    }
  }

  Future<void> _stopRecording() async {
    try {
      setState(() => _isProcessing = true);

      final record = await _recordService.stopRecordingAndTranscribe();

      if (record != null) {
        setState(() {
          _recordedText = record.text;
          _statusMessage = '录音完成！';
          _isRecording = false;
        });

        // 显示成功提示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('记录已保存'),
              duration: Duration(seconds: 2),
            ),
          );

          // 2秒后返回上一页
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.pop(context, true);
          }
        }
      } else {
        debugPrint('[RecordingScreen] 语音识别返回空值');
        _showErrorMessage(
            '语音识别失败或无音频输入\n\n诊断:\n1. 检查麦克风权限\n2. 说话是否足够清晰\n3. 虚拟机可能不支持STT');
        setState(() => _isRecording = false);
      }
    } catch (e) {
      debugPrint('[RecordingScreen] 停止录音异常: $e');
      _showErrorMessage('停止录音失败: $e');
      setState(() => _isRecording = false);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _autoStopRecording() async {
    // 当到达60秒时自动停止
    if (_isRecording && _recordingStartTime != null) {
      final elapsed = DateTime.now().difference(_recordingStartTime!).inSeconds;
      if (elapsed >= _maxRecordingDuration) {
        await _stopRecording();
      }
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRecording,
      onPopInvoked: (didPop) async {
        if (_isRecording && !didPop) {
          // 如果正在录音，显示确认对话框
          final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('放弃录音'),
                  content: const Text('您正在录音，确定要放弃吗？'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('继续录音'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('放弃'),
                    ),
                  ],
                ),
              ) ??
              false;
          if (confirmed && context.mounted) {
            // 取消录音和语音识别
            _recordService.cancelRecording();
            Navigator.pop(context);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('语音录制'),
          centerTitle: true,
          elevation: 2,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 麦克风圆形进度指示器
              if (_isRecording && _recordingStartTime != null)
                StreamBuilder<int>(
                  stream: _timerStream(),
                  builder: (context, snapshot) {
                    final elapsed = snapshot.data ?? 0;
                    final progress =
                        (elapsed / _maxRecordingDuration).clamp(0.0, 1.0);

                    // 检查是否需要自动停止
                    if (elapsed >= _maxRecordingDuration && _isRecording) {
                      Future.microtask(() => _autoStopRecording());
                    }

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        // 绿色进度圆
                        SizedBox(
                          width: 180,
                          height: 180,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 8,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color.lerp(
                                Colors.green,
                                Colors.red,
                                progress,
                              )!,
                            ),
                            backgroundColor: Colors.grey[300],
                          ),
                        ),
                        // 麦克风图标
                        Icon(
                          Icons.mic,
                          size: 100,
                          color: _isRecording ? Colors.red : Colors.blue,
                        ),
                      ],
                    );
                  },
                )
              else
                // 未录音时的麦克风图标
                Icon(
                  Icons.mic,
                  size: 120,
                  color: _isRecording ? Colors.red : Colors.blue,
                ),
              const SizedBox(height: 32),

              // 状态文本
              Text(
                _statusMessage.isEmpty
                    ? (_isRecording ? '正在录音中...' : '按住按钮开始录音')
                    : _statusMessage,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // 计时器
              if (_isRecording && _recordingStartTime != null)
                StreamBuilder<int>(
                  stream: _timerStream(),
                  builder: (context, snapshot) {
                    final elapsed = snapshot.data ?? 0;
                    final remaining = _maxRecordingDuration - elapsed;
                    final duration = Duration(seconds: elapsed);
                    return Column(
                      children: [
                        Text(
                          AudioUtils.formatDuration(
                              duration.inSeconds.toDouble()),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '还可录音 ${remaining}s',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.orange,
                                  ),
                        ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 48),

              // 识别文本显示
              if (_recordedText.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '识别结果:',
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _recordedText,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              const Spacer(),

              // 按钮区域
              Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    GestureDetector(
                      onLongPressStart: (_) {
                        if (!_isRecording && !_isProcessing) {
                          _startRecording();
                        }
                      },
                      onLongPressEnd: (_) {
                        if (_isRecording && !_isProcessing) {
                          _stopRecording();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 48,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: _isRecording ? Colors.red : Colors.blue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _isRecording ? '松开停止' : '按住录音',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (_isProcessing)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Stream<int> _timerStream() {
    return Stream.periodic(
      const Duration(seconds: 1),
      (count) {
        if (_recordingStartTime != null && _isRecording) {
          return DateTime.now().difference(_recordingStartTime!).inSeconds;
        }
        return 0;
      },
    );
  }
}
