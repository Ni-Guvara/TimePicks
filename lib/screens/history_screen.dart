import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;
import 'detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late RecordService _recordService;
  List<RecordModel> _records = [];
  List<RecordModel> _filteredRecords = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _favoriteIds = {};
  final Set<String> _selectedTags = {};
  bool _showFavoritesOnly = false;

  // 批量操作相关
  bool _isBatchMode = false;
  final Set<String> _selectedRecordIds = {};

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
    _loadRecords();
    _searchController.addListener(_searchRecords);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    setState(() => _isLoading = true);
    try {
      final records = await _recordService.getAllRecords();
      setState(() {
        _records = records;
        _isLoading = false;
      });
      // 加载后重新应用过滤条件
      _applyFilters();
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('加载记录失败: $e');
    }
  }

  void _searchRecords() {
    _applyFilters();
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _filteredRecords = _records.where((record) {
        // 收藏条件
        final matchesFavorite = !_showFavoritesOnly || record.isFavorite;

        // 搜索条件
        final matchesSearch = query.isEmpty ||
            record.text.toLowerCase().contains(query) ||
            record.title.toLowerCase().contains(query) ||
            format_utils.DateTimeUtils.formatDateTime(record.createdAt)
                .toLowerCase()
                .contains(query);

        // 标签条件
        final matchesTags = _selectedTags.isEmpty ||
            _selectedTags.any((tag) => record.tags.contains(tag));

        return matchesFavorite && matchesSearch && matchesTags;
      }).toList();
    });
  }

  Map<String, List<RecordModel>> _groupByDate(List<RecordModel> records) {
    final Map<String, List<RecordModel>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final record in records) {
      final recordDate = DateTime(
          record.createdAt.year, record.createdAt.month, record.createdAt.day);
      String key;

      if (recordDate == today) {
        key = '今天';
      } else if (recordDate == yesterday) {
        key = '昨天';
      } else {
        key = '更早';
      }

      grouped.putIfAbsent(key, () => []).add(record);
    }

    return grouped;
  }

  Future<void> _deleteRecord(String id) async {
    try {
      await _recordService.deleteRecord(id);
      _loadRecords();
      _showSnackBar('记录已删除');
    } catch (e) {
      _showErrorSnackBar('删除失败: $e');
    }
  }

  void _toggleFavorite(String id) {
    setState(() {
      if (_favoriteIds.contains(id)) {
        _favoriteIds.remove(id);
      } else {
        _favoriteIds.add(id);
      }
    });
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
                ).then((_) => _loadRecords());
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
    return (color.withOpacity(0.1), color);
  }

  /// 构建改进的记录卡片显示（包含时长、标签等）
  Widget _buildEnhancedRecordCard(RecordModel record) {
    final timeStr =
        format_utils.DateTimeUtils.formatRelativeTime(record.createdAt);
    final durationStr = format_utils.AudioUtils.formatDuration(record.duration);

    final card = GestureDetector(
      onTap: () {
        if (_isBatchMode) {
          setState(() {
            if (_selectedRecordIds.contains(record.id)) {
              _selectedRecordIds.remove(record.id);
            } else {
              _selectedRecordIds.add(record.id);
            }
          });
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailScreen(record: record),
            ),
          ).then((_) => _loadRecords());
        }
      },
      onLongPress: () {
        if (!_isBatchMode) {
          _showRecordContextMenu(record);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTheme.paddingM),
        padding: const EdgeInsets.all(AppTheme.paddingM),
        decoration: BoxDecoration(
          color: AppTheme.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: _selectedRecordIds.contains(record.id)
                ? AppTheme.primaryPink
                : AppTheme.gray.withOpacity(0.3),
            width: _selectedRecordIds.contains(record.id) ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题和时间
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_isBatchMode)
                  Checkbox(
                    value: _selectedRecordIds.contains(record.id),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedRecordIds.add(record.id);
                        } else {
                          _selectedRecordIds.remove(record.id);
                        }
                      });
                    },
                    activeColor: AppTheme.primaryPink,
                  )
                else
                  const SizedBox(width: 0),
                Expanded(
                  child: Text(
                    record.title.isEmpty ? '未命名记录' : record.title,
                    style: const TextStyle(
                      color: AppTheme.textDark,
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
                        color: AppTheme.darkGray,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!_isBatchMode)
                      // 快速收藏按钮
                      GestureDetector(
                        onTap: () async {
                          record.isFavorite = !record.isFavorite;
                          try {
                            await context
                                .read<RecordService>()
                                .updateRecord(record);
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
                    if (!_isBatchMode) const SizedBox(width: 6),
                    if (!_isBatchMode)
                      // 快速播放按钮
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  DetailScreen(record: record),
                            ),
                          ).then((_) => _loadRecords());
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryPink.withOpacity(0.1),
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
                color: AppTheme.textDark.withOpacity(0.7),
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
                    color: AppTheme.darkGray,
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

    // 批量模式下不使用滑动操作
    if (_isBatchMode) {
      return card;
    }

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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) {
        // 从其他屏幕返回时刷新数据
        if (didPop) {
          _loadRecords();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: _isBatchMode
              ? Text('已选择 ${_selectedRecordIds.length} 条')
              : const Text('历史记录'),
          centerTitle: true,
          elevation: 0,
          backgroundColor: AppTheme.white,
          actions: [
            if (!_isBatchMode)
              IconButton(
                icon: const Icon(Icons.done_all),
                tooltip: '批量操作',
                onPressed: () {
                  setState(() => _isBatchMode = true);
                },
              ),
            if (_isBatchMode)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isBatchMode = false;
                    _selectedRecordIds.clear();
                  });
                },
              ),
          ],
        ),
        body: Column(
          children: [
            // 批量操作工具栏
            if (_isBatchMode)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.paddingM,
                  vertical: AppTheme.paddingM,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryPink.withOpacity(0.1),
                  border: Border(
                    bottom: BorderSide(
                      color: AppTheme.primaryPink.withOpacity(0.3),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: _selectedRecordIds.length ==
                              _filteredRecords.length &&
                          _filteredRecords.isNotEmpty,
                      onChanged: (_) {
                        setState(() {
                          if (_selectedRecordIds.length ==
                              _filteredRecords.length) {
                            _selectedRecordIds.clear();
                          } else {
                            _selectedRecordIds
                                .addAll(_filteredRecords.map((r) => r.id));
                          }
                        });
                      },
                      activeColor: AppTheme.primaryPink,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '全选',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    if (_selectedRecordIds.isNotEmpty) ...[
                      PopupMenuButton(
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            child: const Row(
                              children: [
                                Icon(Icons.star, size: 20),
                                SizedBox(width: 8),
                                Text('批量收藏'),
                              ],
                            ),
                            onTap: _batchFavorite,
                          ),
                          PopupMenuItem(
                            child: const Row(
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 20, color: Colors.red),
                                SizedBox(width: 8),
                                Text('批量删除',
                                    style: TextStyle(color: Colors.red)),
                              ],
                            ),
                            onTap: _batchDelete,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            // 搜索栏
            Padding(
              padding: const EdgeInsets.all(AppTheme.paddingM),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: '搜索记录...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _searchRecords();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    borderSide: const BorderSide(color: AppTheme.gray),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    borderSide: const BorderSide(color: AppTheme.gray),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    borderSide:
                        const BorderSide(color: AppTheme.primaryPink, width: 2),
                  ),
                ),
                onChanged: (value) => setState(() {}),
              ),
            ),
            // 快速过滤按钮
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.paddingM,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // 收藏过滤按钮
                    FilterChip(
                      label: const Text('❤️ 收藏'),
                      selected: _showFavoritesOnly,
                      onSelected: (selected) {
                        setState(() {
                          _showFavoritesOnly = selected;
                        });
                        _applyFilters();
                      },
                      selectedColor: Colors.red.withOpacity(0.3),
                      backgroundColor: Colors.grey.withOpacity(0.1),
                    ),
                    const SizedBox(width: 8),
                    // 标签快速过滤
                    ..._availableTags.map((tag) {
                      final isSelected = _selectedTags.contains(tag);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(tag),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTags.add(tag);
                              } else {
                                _selectedTags.remove(tag);
                              }
                            });
                            _applyFilters();
                          },
                          selectedColor: _getTagColorPair(tag).$1,
                          backgroundColor: Colors.grey.withOpacity(0.1),
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),
            // 记录列表
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredRecords.isEmpty
                      ? Center(
                          child: Text(
                            _searchController.text.isEmpty
                                ? '还没有记录'
                                : '没有找到匹配的记录',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppTheme.darkGray),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.paddingM,
                            vertical: AppTheme.paddingM,
                          ),
                          itemCount: _groupByDate(_filteredRecords).length * 2,
                          itemBuilder: (context, index) {
                            final groupedRecords =
                                _groupByDate(_filteredRecords);
                            final keys = ['今天', '昨天', '更早'];
                            final visibleKeys = keys
                                .where((k) => groupedRecords.containsKey(k))
                                .toList();

                            final groupIndex = index ~/ 2;
                            final isHeader = index % 2 == 0;

                            if (groupIndex >= visibleKeys.length) {
                              return const SizedBox.shrink();
                            }

                            final groupKey = visibleKeys[groupIndex];
                            final groupRecords = groupedRecords[groupKey] ?? [];

                            if (isHeader) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                  top: AppTheme.paddingM,
                                  bottom: AppTheme.paddingS,
                                ),
                                child: Text(
                                  groupKey,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              );
                            } else {
                              return Column(
                                children: [
                                  ...List.generate(
                                    groupRecords.length,
                                    (idx) => _buildEnhancedRecordCard(
                                        groupRecords[idx]),
                                  ),
                                ],
                              );
                            }
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  /// 批量收藏
  Future<void> _batchFavorite() async {
    if (_selectedRecordIds.isEmpty) return;

    try {
      final selectedRecords =
          _records.where((r) => _selectedRecordIds.contains(r.id)).toList();

      for (var record in selectedRecords) {
        record.isFavorite = true;
        await _recordService.updateRecord(record);
      }

      setState(() {
        _isBatchMode = false;
        _selectedRecordIds.clear();
      });
      _loadRecords();
      _showSnackBar('已批量收藏 ${selectedRecords.length} 条记录');
    } catch (e) {
      _showErrorSnackBar('操作失败: $e');
    }
  }

  /// 批量删除
  Future<void> _batchDelete() async {
    if (_selectedRecordIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确定要删除？'),
        content: Text('将删除 ${_selectedRecordIds.length} 条记录，此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      for (var id in _selectedRecordIds) {
        await _deleteRecord(id);
      }

      setState(() {
        _isBatchMode = false;
        _selectedRecordIds.clear();
      });
      _loadRecords();
      _showSnackBar('已批量删除');
    } catch (e) {
      _showErrorSnackBar('删除失败: $e');
    }
  }
}
