import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../widgets/record_button.dart';
import '../widgets/record_card.dart';
import 'detail_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  late RecordService _recordService;
  List<RecordModel> _recentRecords = [];
  bool _isLoading = true;
  int _currentTabIndex = 0;
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    _recordService = context.read<RecordService>();
    _loadRecentRecords();
  }

  Future<void> _loadRecentRecords() async {
    try {
      final records = await _recordService.getAllRecords();
      setState(() {
        _recentRecords = records.take(3).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('加载记录失败: $e');
    }
  }

  Future<void> _startRecording() async {
    try {
      setState(() {
        _isRecording = true;
      });

      final success = await _recordService.startRecording();
      if (!success) {
        _showErrorSnackBar('无法启动录音，请检查麦克风权限');
        setState(() => _isRecording = false);
      }
    } catch (e) {
      _showErrorSnackBar('启动录音失败: $e');
      setState(() => _isRecording = false);
    }
  }

  Future<void> _stopRecording() async {
    try {
      setState(() => _isRecording = false);

      final record = await _recordService.stopRecordingAndTranscribe();

      if (record != null) {
        _showSnackBar('记录已保存');
        _loadRecentRecords();
      } else {
        _showErrorSnackBar('语音识别失败或无音频输入');
      }
    } catch (e) {
      _showErrorSnackBar('停止录音失败: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorRed,
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildCaptureTab(),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: screens[_currentTabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTabIndex,
        onTap: (index) => setState(() => _currentTabIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.mic),
            label: '录音',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: '历史',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureTab() {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.homeGradient),
      child: SafeArea(
        child: Column(
          children: [
            // 顶部栏
            Padding(
              padding: const EdgeInsets.all(AppTheme.paddingM),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '语音随记',
                    style: TextStyle(
                      color: AppTheme.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _currentTabIndex = 2),
                    child: Container(
                      padding: const EdgeInsets.all(AppTheme.paddingS),
                      decoration: BoxDecoration(
                        color: AppTheme.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      ),
                      child: const Icon(
                        Icons.settings,
                        color: AppTheme.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 大录音按钮 + 提示文字
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RecordButton(
                    onPressed: () {}, // 不使用 tap，只用长按
                    onLongPressStart: _startRecording,
                    onLongPressEnd: _stopRecording,
                    isRecording: _isRecording,
                    size: 140,
                  ),
                  const SizedBox(height: AppTheme.paddingL),
                  Text(
                    _isRecording ? '松开停止录音' : '按住按钮开始录音',
                    style: const TextStyle(
                      color: AppTheme.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // 最近记录卡片
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.paddingM,
                vertical: AppTheme.paddingL,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '最近记录',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.white,
                        ),
                  ),
                  const SizedBox(height: AppTheme.paddingM),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.all(AppTheme.paddingM),
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.white,
                        ),
                      ),
                    )
                  else if (_recentRecords.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(AppTheme.paddingL),
                      decoration: BoxDecoration(
                        color: AppTheme.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                      child: const Text(
                        '还没有记录，开始录音吧！',
                        style: TextStyle(
                          color: AppTheme.white,
                          fontSize: 14,
                        ),
                      ),
                    )
                  else
                    ...List.generate(
                      _recentRecords.length,
                      (index) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTheme.paddingM),
                        child: RecordCard(
                          record: _recentRecords[index],
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    DetailScreen(record: _recentRecords[index]),
                              ),
                            ).then((_) => _loadRecentRecords());
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
