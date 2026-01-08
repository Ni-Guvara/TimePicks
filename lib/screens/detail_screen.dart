import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;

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
  bool _isLoading = false;
  bool _isFavorited = false;
  bool _isEditingTitle = false;
  bool _isEditingText = false;
  bool _hasChanges = false;
  bool _isPlaying = false;
  double _playbackPosition = 0;

  @override
  void initState() {
    super.initState();
    _recordService = context.read<RecordService>();
    
    // 从文本前几个词生成标题
    final title = _generateTitle(widget.record.text);
    _titleController = TextEditingController(text: title);
    _textController = TextEditingController(text: widget.record.text);
    
    _textController.addListener(() {
      setState(() =>
          _hasChanges = _textController.text != widget.record.text ||
              _titleController.text != title);
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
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
    return firstLine.length > 20
        ? firstLine.substring(0, 20)
        : firstLine;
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

  void _toggleFavorite() {
    setState(() => _isFavorited = !_isFavorited);
    _showSnackBar(_isFavorited ? '已收藏' : '已取消收藏');
  }

  Future<void> _playAudio() async {
    setState(() => _isPlaying = !_isPlaying);
    if (_isPlaying) {
      _showSnackBar('播放中...');
      // 实际应用中这里应该使用真实的音频播放器
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(() => _isPlaying = false);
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
              color: _isFavorited
                  ? AppTheme.warningOrange
                  : AppTheme.darkGray,
            ),
            onPressed: _toggleFavorite,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: AppTheme.errorRed,
            onPressed: _deleteRecord,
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
                      padding:
                          const EdgeInsets.symmetric(vertical: AppTheme.paddingM),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusL),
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
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusS),
                          child: LinearProgressIndicator(
                            value: _playbackPosition,
                            minHeight: 4,
                            backgroundColor: AppTheme.gray,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.primaryPink,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.paddingS),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              format_utils.AudioUtils.formatDuration(
                                  _playbackPosition *
                                      widget.record.duration),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                            Text(
                              format_utils.AudioUtils.formatDuration(
                                  widget.record.duration),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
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
              onPressed: () => setState(() => _isEditingTitle = !_isEditingTitle),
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
              format_utils.DateTimeUtils.formatDateTime(widget.record.createdAt),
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
          ],
        ),
      ),
    );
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
