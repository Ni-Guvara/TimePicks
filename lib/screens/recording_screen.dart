import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _recordService = context.read<RecordService>();
  }

  Future<void> _startRecording() async {
    try {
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
        _showErrorMessage('语音识别失败或无音频输入');
        setState(() => _isRecording = false);
      }
    } catch (e) {
      _showErrorMessage('停止录音失败: $e');
      setState(() => _isRecording = false);
    } finally {
      setState(() => _isProcessing = false);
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
              // 麦克风图标
              Icon(
                Icons.mic,
                size: 120,
                color: _isRecording ? Colors.red : Colors.blue,
              ),
              const SizedBox(height: 32),

              // 状态文本
              Text(
                _statusMessage.isEmpty ? '按下麦克风按钮开始录音' : _statusMessage,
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
                    final duration = Duration(seconds: elapsed);
                    return Text(
                      AudioUtils.formatDuration(duration.inSeconds.toDouble()),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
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
                    if (!_isRecording && !_isProcessing)
                      ElevatedButton(
                        onPressed: _startRecording,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 48,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '开始录音',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    if (_isRecording)
                      ElevatedButton(
                        onPressed: _isProcessing ? null : _stopRecording,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 48,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '结束录音',
                          style: TextStyle(fontSize: 16),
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
