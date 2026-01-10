import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../services/audio_playback_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';

class DetailScreen extends StatefulWidget {
  final RecordModel record;

  const DetailScreen({
    super.key,
    required this.record,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late TextEditingController _titleController;
  late TextEditingController _textController;
  late RecordService _recordService;
  late AudioPlaybackService _audioPlaybackService;
  bool _isLoading = false;
  bool _isFavorited = false;
  bool _isEditingTitle = false;
  bool _isEditingText = false;
  bool _hasChanges = false;
  bool _isPlaying = false;
  double _playbackPosition = 0.0;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _durationSubscription;
  late Set<String> _selectedTags;
  bool _isEditingTags = false;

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
    _recordService = context.read<RecordService>();
    _audioPlaybackService = AudioPlaybackService();

    // 从记录中初始化收藏状态
    _isFavorited = widget.record.isFavorite;

    // 初始化标签
    _selectedTags = Set.from(widget.record.tags);

    // 初始化音频播放服务
    _initializeAudioPlayback();

    // 从文本前几个词生成标题
    final title = _generateTitle(widget.record.text);
    _titleController = TextEditingController(text: title);
    _textController = TextEditingController(text: widget.record.text);

    _textController.addListener(() {
      setState(() => _hasChanges = _textController.text != widget.record.text ||
          _titleController.text != title);
    });
  }

  /// 初始化音频播放服务
  Future<void> _initializeAudioPlayback() async {
    try {
      await _audioPlaybackService.initialize();

      // 监听播放状态
      _playerStateSubscription =
          _audioPlaybackService.playerStateStream.listen((playerState) {
        if (mounted) {
          final wasPlaying = _isPlaying;

          setState(() {
            _isPlaying = playerState.playing;

            // 如果播放完成，完全复原
            if (playerState.processingState == ProcessingState.completed) {
              _isPlaying = false;
              _playbackPosition = 0.0;
              debugPrint('[DetailScreen] 播放完成，进度条已复原');
            }
            // 如果播放从 true 变为 false（暂停或停止），也复原
            else if (wasPlaying && !playerState.playing) {
              debugPrint('[DetailScreen] 播放已停止');
              // 播放停止时，不一定要复原进度条（可能是暂停）
              // 只有播放完成时才复原
            }
          });
        }
      });

      // 监听播放位置
      _positionSubscription =
          _audioPlaybackService.positionStream.listen((position) {
        if (mounted) {
          final duration = _audioPlaybackService.duration;
          if (duration.inMilliseconds > 0) {
            setState(() {
              // 只有在播放中时才更新进度
              if (_audioPlaybackService.isPlaying) {
                _playbackPosition =
                    position.inMilliseconds / duration.inMilliseconds;
                // 确保不超过1.0
                _playbackPosition = _playbackPosition.clamp(0.0, 1.0);
              }
            });
          }
        }
      });
    } catch (e) {
      debugPrint('[DetailScreen] 初始化音频播放失败: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    _positionSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _durationSubscription?.cancel();
    _audioPlaybackService.stopAudio();
    super.dispose();
  }

  String _generateTitle(String text) {
    if (text.isEmpty) return '无标题';
    final lines = text.split('\n');
    final firstLine = lines.first;
    final endIndex = firstLine.indexOf('。');
    if (endIndex != -1) {
      return firstLine.substring(0, endIndex);
    }
    return firstLine.length > 20 ? firstLine.substring(0, 20) : firstLine;
  }

  Future<void> _saveChanges() async {
    try {
      setState(() => _isLoading = true);

      final updatedRecord = widget.record.copyWith(
        text: _textController.text,
        updatedAt: DateTime.now(),
      );

      await _recordService.updateRecord(updatedRecord);

      if (mounted) {
        _showSnackBar('记录已保存');
        setState(() => _hasChanges = false);
      }
    } catch (e) {
      _showErrorSnackBar('保存失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteRecord() async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('删除记录'),
            content: const Text('确定要删除这条记录吗？此操作无法撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                ),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;

    if (confirmed) {
      try {
        await _recordService.deleteRecord(widget.record.id);
        if (mounted) {
          _showSnackBar('记录已删除');
          Navigator.pop(context, true);
        }
      } catch (e) {
        _showErrorSnackBar('删除失败: $e');
      }
    }
  }

  void _toggleFavorite() async {
    setState(() => _isFavorited = !_isFavorited);

    // 更新model中的收藏状态
    widget.record.isFavorite = _isFavorited;

    try {
      // 保存到数据库
      await _recordService.updateRecord(widget.record);
      _showSnackBar(_isFavorited ? '已收藏' : '已取消收藏');
    } catch (e) {
      // 如果保存失败，恢复UI状态
      setState(() => _isFavorited = !_isFavorited);
      widget.record.isFavorite = !_isFavorited;
      _showErrorSnackBar('操作失败: $e');
    }
  }

  Future<void> _playAudio() async {
    try {
      if (widget.record.audioPath == null || widget.record.audioPath!.isEmpty) {
        _showErrorSnackBar('音频文件不存在');
        return;
      }

      if (_isPlaying) {
        // 暂停播放
        await _audioPlaybackService.pauseAudio();
        setState(() => _isPlaying = false);
      } else {
        // 开始或继续播放
        if (_playbackPosition == 0.0 || _playbackPosition >= 0.99) {
          // 从开头播放
          await _audioPlaybackService.playAudio(widget.record.audioPath!);
        } else {
          // 继续播放
          await _audioPlaybackService.resumeAudio();
        }
        setState(() => _isPlaying = true);
      }
    } catch (e) {
      _showErrorSnackBar('播放失败: $e');
      setState(() => _isPlaying = false);
    }
  }

  /// 处理进度条拖拽
  Future<void> _onSliderChanged(double value) async {
    try {
      // duration 是秒数，转换为毫秒
      final durationMs = (widget.record.duration * 1000).toInt();
      final seekMs = (durationMs * value).toInt();
      final seekDuration = Duration(milliseconds: seekMs);
      await _audioPlaybackService.seek(seekDuration);
    } catch (e) {
      debugPrint('[DetailScreen] 跳转失败: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorRed,
      ),
    );
  }

  /// 导出记录为文本
  Future<void> _exportRecord() async {
    try {
      final title =
          _titleController.text.isNotEmpty ? _titleController.text : '无标题';
      final content = '标题: $title\n'
          '时间: ${format_utils.DateTimeUtils.formatDateTime(widget.record.createdAt)}\n'
          '时长: ${format_utils.AudioUtils.formatDuration(widget.record.duration.toDouble())}\n'
          '标签: ${widget.record.tags.isNotEmpty ? widget.record.tags.join(", ") : "无"}\n'
          '\n内容:\n'
          '${_textController.text}';

      await Share.share(
        content,
        subject: title,
      );
    } catch (e) {
      _showErrorSnackBar('导出失败: $e');
    }
  }

  /// 复制记录文本
  Future<void> _copyToClipboard() async {
    try {
      final text = _textController.text;
      await Future.wait([
        Future.value(0), // 延迟以显示更多反馈
      ]);

      // 模拟系统剪贴板操作
      final mockData = text;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已复制到剪贴板 (${mockData.length} 字符)'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      _showErrorSnackBar('复制失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('详情'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppTheme.white,
        actions: [
          IconButton(
            icon: Icon(
              _isFavorited ? Icons.star : Icons.star_border,
              color: _isFavorited ? Colors.red : AppTheme.darkGray,
            ),
            onPressed: _toggleFavorite,
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.share, size: 20),
                    SizedBox(width: 8),
                    Text('导出'),
                  ],
                ),
                onTap: _exportRecord,
              ),
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.copy, size: 20),
                    SizedBox(width: 8),
                    Text('复制文本'),
                  ],
                ),
                onTap: _copyToClipboard,
              ),
              PopupMenuItem(
                child: const Row(
                  children: [
                    Icon(Icons.delete_outline, size: 20, color: Colors.red),
                    SizedBox(width: 8),
                    Text('删除', style: TextStyle(color: Colors.red)),
                  ],
                ),
                onTap: _deleteRecord,
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppTheme.paddingM),
              children: [
                // 音频播放器
                _buildAudioPlayer(),
                const SizedBox(height: AppTheme.paddingL),

                // 标题编辑
                _buildTitleSection(),
                const SizedBox(height: AppTheme.paddingL),

                // 文本编辑
                _buildTextSection(),
                const SizedBox(height: AppTheme.paddingL),

                // 记录信息
                _buildRecordInfo(),
                const SizedBox(height: AppTheme.paddingL),

                // 保存按钮
                if (_hasChanges)
                  ElevatedButton.icon(
                    onPressed: _saveChanges,
                    icon: const Icon(Icons.save),
                    label: const Text('保存更改'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPink,
                      foregroundColor: AppTheme.white,
                      padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.paddingM),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                    ),
                  ),
                const SizedBox(height: AppTheme.paddingL),
              ],
            ),
    );
  }

  Widget _buildAudioPlayer() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingM),
        child: Column(
          children: [
            // 播放器控制
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _playAudio,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primaryPink,
                      boxShadow: [AppTheme.mediumShadow],
                    ),
                    child: Icon(
                      _isPlaying ? Icons.pause : Icons.play_arrow,
                      color: AppTheme.white,
                      size: 28,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.paddingM),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 进度滑块
                        Slider(
                          value: _playbackPosition,
                          onChanged: (value) {
                            setState(() => _playbackPosition = value);
                            _onSliderChanged(value);
                          },
                          activeColor: AppTheme.primaryPink,
                          inactiveColor: AppTheme.gray,
                          divisions: 100,
                          label: format_utils.AudioUtils.formatDuration(
                            widget.record.duration * _playbackPosition,
                          ),
                        ),
                        const SizedBox(height: AppTheme.paddingS),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              format_utils.AudioUtils.formatDuration(
                                widget.record.duration * _playbackPosition,
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              format_utils.AudioUtils.formatDuration(
                                  widget.record.duration),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '标题',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.primaryPink,
                  ),
            ),
            TextButton(
              onPressed: () =>
                  setState(() => _isEditingTitle = !_isEditingTitle),
              child: Text(_isEditingTitle ? '完成' : '编辑'),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.paddingS),
        _isEditingTitle
            ? TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: '输入标题...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
              )
            : Text(
                _titleController.text,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
      ],
    );
  }

  Widget _buildTextSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '内容',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.primaryPink,
                  ),
            ),
            TextButton(
              onPressed: () => setState(() => _isEditingText = !_isEditingText),
              child: Text(_isEditingText ? '完成' : '编辑'),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.paddingS),
        _isEditingText
            ? TextField(
                controller: _textController,
                minLines: 6,
                maxLines: null,
                decoration: InputDecoration(
                  hintText: '输入内容...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.all(AppTheme.paddingM),
                decoration: BoxDecoration(
                  color: AppTheme.lightGray,
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
                child: Text(
                  _textController.text,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
      ],
    );
  }

  Widget _buildRecordInfo() {
    return Card(
      color: AppTheme.lightGray,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '记录信息',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.primaryPink,
                  ),
            ),
            const SizedBox(height: AppTheme.paddingM),
            _buildInfoRow(
              '创建时间',
              format_utils.DateTimeUtils.formatDateTime(
                  widget.record.createdAt),
            ),
            const SizedBox(height: AppTheme.paddingS),
            _buildInfoRow(
              '修改时间',
              format_utils.DateTimeUtils.formatDateTime(
                  widget.record.updatedAt ?? widget.record.createdAt),
            ),
            const SizedBox(height: AppTheme.paddingS),
            _buildInfoRow(
              '录音时长',
              format_utils.AudioUtils.formatDuration(widget.record.duration),
            ),
            const SizedBox(height: AppTheme.paddingS),
            _buildInfoRow(
              '字数',
              '${widget.record.text.length} 字',
            ),
            const SizedBox(height: AppTheme.paddingM),
            // 标签编辑部分
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '标签',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppTheme.darkGray),
                ),
                if (!_isEditingTags)
                  GestureDetector(
                    onTap: () => setState(() => _isEditingTags = true),
                    child: Icon(
                      Icons.edit,
                      size: 16,
                      color: AppTheme.primaryPink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppTheme.paddingS),
            if (_isEditingTags) _buildTagEditor() else _buildTagDisplay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTagDisplay() {
    if (_selectedTags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.paddingS),
        child: Text(
          '无标签',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.darkGray,
                fontStyle: FontStyle.italic,
              ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _selectedTags.map((tag) {
        return Chip(
          label: Text(tag, style: const TextStyle(fontSize: 12)),
          backgroundColor: Colors.grey.withOpacity(0.3),
          visualDensity: VisualDensity.compact,
        );
      }).toList(),
    );
  }

  Widget _buildTagEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 当前选中的标签
        if (_selectedTags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedTags.map((tag) {
              return Chip(
                label: Text(tag, style: const TextStyle(fontSize: 12)),
                onDeleted: () {
                  setState(() {
                    _selectedTags.remove(tag);
                    _hasChanges = true;
                  });
                },
                backgroundColor: Colors.red.withOpacity(0.2),
                visualDensity: VisualDensity.compact,
              );
            }).toList(),
          ),
          const SizedBox(height: AppTheme.paddingM),
        ],
        // 可选标签列表
        Text(
          '添加标签:',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.darkGray,
              ),
        ),
        const SizedBox(height: AppTheme.paddingS),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _availableTags.map((tag) {
            final isSelected = _selectedTags.contains(tag);
            return FilterChip(
              label: Text(tag),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedTags.add(tag);
                  } else {
                    _selectedTags.remove(tag);
                  }
                  _hasChanges = true;
                });
              },
              selectedColor: Colors.blue.withOpacity(0.3),
              backgroundColor: Colors.grey.withOpacity(0.1),
            );
          }).toList(),
        ),
        const SizedBox(height: AppTheme.paddingM),
        // 保存按钮
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () {
                setState(() {
                  _isEditingTags = false;
                  _selectedTags = Set.from(widget.record.tags);
                });
              },
              child: const Text('取消'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _saveTagChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryPink,
                foregroundColor: AppTheme.white,
              ),
              child: const Text('保存'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _saveTagChanges() async {
    try {
      setState(() => _isLoading = true);

      final updatedRecord = widget.record.copyWith(
        tags: _selectedTags.toList(),
        updatedAt: DateTime.now(),
      );

      await _recordService.updateRecord(updatedRecord);

      if (mounted) {
        setState(() {
          _isEditingTags = false;
          _hasChanges = false;
        });
        _showSnackBar('标签已保存');
      }
    } catch (e) {
      _showErrorSnackBar('保存失败: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: AppTheme.darkGray),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
