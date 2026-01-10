import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;
import '../widgets/record_button.dart';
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
  DateTime? _recordingStartTime;
  static const int _maxRecordingDuration = 60;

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

  /// 获取日期分组标签（今天、昨天、本周、更早）
  String _getDateLabel(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));
    final dateOnly = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (dateOnly == today) {
      return '今天';
    } else if (dateOnly == yesterday) {
      return '昨天';
    } else if (dateOnly.isAfter(weekAgo)) {
      return '本周';
    } else {
      return '更早';
    }
  }

  /// 获取标签对应的颜色
  Map<String, Color> _getTagColors() {
    return {
      '工作': const Color(0xFF3B82F6), // 蓝色
      '笔记': const Color(0xFF8B5CF6), // 紫色
      '日记': const Color(0xFFEC4899), // 粉红色
      '生活': const Color(0xFF10B981), // 绿色
      '会议': const Color(0xFFF59E0B), // 琥珀色
      '想法': const Color(0xFFEF4444), // 红色
    };
  }

  /// 获取标签的背景和文字颜色
  (Color bgColor, Color textColor) _getTagColorPair(String tag) {
    final colors = _getTagColors();
    final color = colors[tag] ?? const Color(0xFF6B7280); // 默认灰色
    return (color.withOpacity(0.2), color);
  }

  /// 构建改进的记录卡片显示（包含时长、标签等）
  Widget _buildEnhancedRecordCard(RecordModel record) {
    final timeStr =
        format_utils.DateTimeUtils.formatRelativeTime(record.createdAt);
    final durationStr = format_utils.AudioUtils.formatDuration(record.duration);

    final card = GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailScreen(record: record),
          ),
        ).then((_) => _loadRecentRecords());
      },
      onLongPress: () {
        _showRecordContextMenu(record);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingM),
        padding: const EdgeInsets.all(AppTheme.paddingM),
        decoration: BoxDecoration(
          color: AppTheme.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(color: AppTheme.white.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题和时间
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    record.title.isEmpty ? '未命名记录' : record.title,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 快速收藏按钮
                    GestureDetector(
                      onTap: () async {
                        record.isFavorite = !record.isFavorite;
                        try {
                          await _recordService.updateRecord(record);
                          setState(() {});
                          _showSnackBar(
                            record.isFavorite ? '已收藏' : '已取消收藏',
                          );
                        } catch (e) {
                          record.isFavorite = !record.isFavorite;
                          _showErrorSnackBar('操作失败: $e');
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          record.isFavorite ? Icons.star : Icons.star_outline,
                          size: 16,
                          color: Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // 快速播放按钮
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailScreen(record: record),
                          ),
                        ).then((_) => _loadRecentRecords());
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPink.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          size: 16,
                          color: AppTheme.primaryPink,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTheme.paddingS),

            // 内容预览
            Text(
              record.text.isEmpty ? '无内容' : record.text,
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppTheme.paddingS),

            // 底部信息（时长和标签）
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '⏱ $durationStr',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                if (record.tags.isNotEmpty)
                  Wrap(
                    spacing: 4,
                    children: record.tags.take(2).map((tag) {
                      final (bgColor, textColor) = _getTagColorPair(tag);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    // 用 Dismissible 包装以支持滑动操作
    return Dismissible(
      key: Key(record.id),
      direction: DismissDirection.horizontal, // 允许双向滑动
      // 向左滑动显示删除选项
      secondaryBackground: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingM),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.9),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: AppTheme.paddingM),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.delete_outline,
                      color: Colors.white, size: 24),
                  const SizedBox(height: 4),
                  const Text('删除',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
      // 向右滑动显示保存选项
      background: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingM),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.9),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppTheme.paddingM),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline,
                      color: Colors.white, size: 24),
                  const SizedBox(height: 4),
                  const Text('保存',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          // 向左滑动 - 显示删除确认对话框
          return await _showActionDialog(
            title: '删除记录？',
            message: '确定要删除这条记录吗？',
            confirmText: '删除',
            confirmColor: Colors.red,
            onConfirm: () async {
              await _deleteRecord(record.id);
            },
          );
        } else {
          // 向右滑动 - 显示保存确认对话框
          return await _showActionDialog(
            title: '保存记录？',
            message: '确定要保存这条记录吗？',
            confirmText: '保存',
            confirmColor: Colors.green,
            onConfirm: () async {
              _showSnackBar('记录已保存');
            },
          );
        }
      },
      child: card,
    );
  }

  /// 显示操作选择对话框
  Future<bool> _showActionDialog({
    required String title,
    required String message,
    required String confirmText,
    required Color confirmColor,
    required VoidCallback onConfirm,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () {
                  onConfirm();
                  Navigator.pop(context, true);
                },
                style: TextButton.styleFrom(
                  foregroundColor: confirmColor,
                ),
                child: Text(confirmText),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// 删除记录
  Future<void> _deleteRecord(String id) async {
    try {
      await _recordService.deleteRecord(id);
      _loadRecentRecords();
      _showSnackBar('记录已删除');
    } catch (e) {
      _showErrorSnackBar('删除失败: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _startRecording() async {
    try {
      HapticFeedback.lightImpact();
      setState(() {
        _isRecording = true;
        _recordingStartTime = DateTime.now();
      });
      final success = await _recordService.startRecording();
      if (!success) {
        _showErrorSnackBar('无法启动录音，请检查麦克风权限');
        setState(() {
          _isRecording = false;
          _recordingStartTime = null;
        });
      }
    } catch (e) {
      _showErrorSnackBar('启动录音失败: $e');
      setState(() {
        _isRecording = false;
        _recordingStartTime = null;
      });
    }
  }

  Future<void> _stopRecording() async {
    try {
      setState(() {
        _isRecording = false;
        _recordingStartTime = null;
      });
      final record = await _recordService.stopRecordingAndTranscribe();
      if (record != null) {
        // 显示编辑对话框
        if (mounted) {
          _showRecordEditDialog(record);
        }
      } else {
        _showErrorSnackBar('语音识别失败或无音频输入');
      }
    } catch (e) {
      _showErrorSnackBar('停止录音失败: $e');
    }
  }

  Future<void> _autoStopRecording() async {
    if (_isRecording && _recordingStartTime != null) {
      final elapsed = DateTime.now().difference(_recordingStartTime!).inSeconds;
      if (elapsed >= _maxRecordingDuration) {
        await _stopRecording();
      }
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

  /// 显示记录长按菜单
  void _showRecordContextMenu(RecordModel record) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                record.title.isEmpty ? '未命名记录' : record.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(height: 1),
            _buildContextMenuItem(
              icon: Icons.edit,
              label: '编辑',
              color: Colors.blue,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailScreen(record: record),
                  ),
                ).then((_) => _loadRecentRecords());
              },
            ),
            _buildContextMenuItem(
              icon: Icons.copy,
              label: '复制文本',
              color: Colors.orange,
              onTap: () async {
                await Future.delayed(const Duration(milliseconds: 100));
                if (context.mounted) Navigator.pop(context);
                _showSnackBar('已复制到剪贴板');
              },
            ),
            _buildContextMenuItem(
              icon: Icons.share,
              label: '分享',
              color: Colors.green,
              onTap: () {
                Navigator.pop(context);
                _showSnackBar('分享功能开发中...');
              },
            ),
            _buildContextMenuItem(
              icon: Icons.delete,
              label: '删除',
              color: Colors.red,
              onTap: () {
                Navigator.pop(context);
                _deleteRecord(record.id);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// 构建菜单项
  Widget _buildContextMenuItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label),
      onTap: onTap,
    );
  }

  void _showRecordEditDialog(RecordModel record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return RecordEditDialog(
          record: record,
          recordService: _recordService,
          onSave: () {
            _loadRecentRecords();
          },
        );
      },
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
        onTap: (index) {
          setState(() => _currentTabIndex = index);
          // 切换到最近记录标签页时刷新数据
          if (index == 0) {
            _loadRecentRecords();
          }
        },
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
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) {
        // 从其他屏幕返回时刷新数据
        if (didPop) {
          _loadRecentRecords();
        }
      },
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.homeGradient),
        child: SafeArea(
          child: Column(
            children: [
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
              // 上半部分：最近记录列表（固定3条，无滚动）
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
                        _recentRecords.length > 3 ? 3 : _recentRecords.length,
                        (index) =>
                            _buildEnhancedRecordCard(_recentRecords[index]),
                      ),
                  ],
                ),
              ),
              // 下半部分：录音按钮
              Expanded(
                flex: 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_recordingStartTime != null && _isRecording)
                          StreamBuilder<int>(
                            stream: _timerStream(),
                            builder: (context, snapshot) {
                              final elapsed = snapshot.data ?? 0;
                              final progress = (elapsed / _maxRecordingDuration)
                                  .clamp(0.0, 1.0);
                              if (elapsed >= _maxRecordingDuration &&
                                  _isRecording) {
                                Future.microtask(() => _autoStopRecording());
                              }
                              return SizedBox(
                                width: 180,
                                height: 180,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 8,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    Colors.greenAccent,
                                  ),
                                  backgroundColor:
                                      Colors.greenAccent.withOpacity(0.15),
                                ),
                              );
                            },
                          ),
                        GestureDetector(
                          onLongPressStart: (_) {
                            if (!_isRecording) {
                              _startRecording();
                            }
                          },
                          onLongPressEnd: (_) {
                            if (_isRecording) {
                              _stopRecording();
                            }
                          },
                          onLongPressCancel: () {
                            if (_isRecording) {
                              _stopRecording();
                            }
                          },
                          child: RecordButton(
                            onPressed: () {},
                            isRecording: _isRecording,
                            size: 140,
                          ),
                        ),
                      ],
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
                    if (_isRecording && _recordingStartTime != null)
                      StreamBuilder<int>(
                        stream: _timerStream(),
                        builder: (context, snapshot) {
                          final elapsed = snapshot.data ?? 0;
                          final duration =
                              Duration(seconds: elapsed.clamp(0, 60));
                          return Padding(
                            padding:
                                const EdgeInsets.only(top: AppTheme.paddingXS),
                            child: Text(
                              format_utils.AudioUtils.formatDuration(
                                duration.inSeconds.toDouble(),
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppTheme.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          );
                        },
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

// 独立的编辑对话框 Widget
class RecordEditDialog extends StatefulWidget {
  final RecordModel record;
  final RecordService recordService;
  final VoidCallback onSave;

  const RecordEditDialog({
    super.key,
    required this.record,
    required this.recordService,
    required this.onSave,
  });

  @override
  State<RecordEditDialog> createState() => _RecordEditDialogState();
}

class _RecordEditDialogState extends State<RecordEditDialog> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late List<String> _selectedTags;
  bool _isSaving = false;

  // 预定义的标签列表
  static const List<String> _availableTags = [
    '工作',
    '笔记',
    '日记',
    '生活',
    '会议',
    '想法'
  ];

  @override
  void initState() {
    super.initState();
    _selectedTags = List.from(widget.record.tags);

    // 如果标题为空，自动生成
    String autoTitle = widget.record.title.isEmpty
        ? _generateAutoTitle(widget.record.text)
        : widget.record.title;

    _titleController = TextEditingController(text: autoTitle);
    _contentController = TextEditingController(text: widget.record.text);
  }

  /// 根据识别的文本内容自动生成标题
  String _generateAutoTitle(String text) {
    if (text.isEmpty) {
      return format_utils.DateTimeUtils.formatDateTime(widget.record.createdAt);
    }

    // 取前25个字符作为标题，超过则加省略号
    String title = text.length > 25 ? text.substring(0, 25) + '...' : text;
    return title;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _handleCancel() {
    Navigator.pop(context);
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    try {
      widget.record.title = _titleController.text;
      widget.record.text = _contentController.text;
      widget.record.tags = _selectedTags;

      await widget.recordService.updateRecord(widget.record);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('记录已保存')),
        );
        widget.onSave();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存失败: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF2A2A2A),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppTheme.radiusXL),
            topRight: Radius.circular(AppTheme.radiusXL),
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.paddingL),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 标题栏
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '编辑记录',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: _handleCancel,
                      child: const Icon(
                        Icons.close,
                        color: AppTheme.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.paddingL),

                // 标题输入框
                Text(
                  '标题',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: AppTheme.paddingS),
                TextField(
                  controller: _titleController,
                  style: const TextStyle(color: AppTheme.white),
                  enabled: !_isSaving,
                  decoration: InputDecoration(
                    hintText: '输入标题',
                    hintStyle: TextStyle(
                      color: AppTheme.white.withOpacity(0.5),
                    ),
                    filled: true,
                    fillColor: AppTheme.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.paddingM,
                      vertical: AppTheme.paddingM,
                    ),
                  ),
                  maxLines: 1,
                ),
                const SizedBox(height: AppTheme.paddingL),

                // 内容输入框
                Text(
                  '内容',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: AppTheme.paddingS),
                TextField(
                  controller: _contentController,
                  style: const TextStyle(color: AppTheme.white),
                  enabled: !_isSaving,
                  decoration: InputDecoration(
                    hintText: '编辑内容',
                    hintStyle: TextStyle(
                      color: AppTheme.white.withOpacity(0.5),
                    ),
                    filled: true,
                    fillColor: AppTheme.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.paddingM,
                      vertical: AppTheme.paddingM,
                    ),
                  ),
                  maxLines: 5,
                  minLines: 3,
                ),
                const SizedBox(height: AppTheme.paddingL),

                // 标签选择
                Text(
                  '标签',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.white,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: AppTheme.paddingS),
                Wrap(
                  spacing: AppTheme.paddingS,
                  runSpacing: AppTheme.paddingS,
                  children: _availableTags.map((tag) {
                    final isSelected = _selectedTags.contains(tag);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedTags.remove(tag);
                          } else {
                            _selectedTags.add(tag);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.paddingM,
                          vertical: AppTheme.paddingS,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.greenAccent
                              : AppTheme.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                          border: Border.all(
                            color: isSelected
                                ? Colors.greenAccent
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: isSelected ? Colors.black : AppTheme.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppTheme.paddingL),

                // 按钮区域
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _handleCancel,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[700],
                          disabledBackgroundColor: Colors.grey[800],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusM),
                          ),
                        ),
                        child: const Text(
                          '取消',
                          style: TextStyle(
                            color: AppTheme.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _handleSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.greenAccent,
                          disabledBackgroundColor: Colors.grey[600],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusM),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.black,
                                  ),
                                ),
                              )
                            : const Text(
                                '保存',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.paddingM),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
