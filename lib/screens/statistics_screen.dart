import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late RecordService _recordService;
  List<RecordModel> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _recordService = context.read<RecordService>();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      final records = await _recordService.getAllRecords();
      if (mounted) {
        setState(() {
          _records = records;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载统计失败: $e')),
        );
      }
    }
  }

  /// 计算总录音时长（秒）
  double _getTotalDuration() {
    return _records.fold(0.0, (sum, record) => sum + record.duration);
  }

  /// 计算平均记录长度
  double _getAverageLength() {
    if (_records.isEmpty) return 0;
    final totalChars =
        _records.fold(0, (sum, record) => sum + record.text.length);
    return totalChars / _records.length;
  }

  /// 计算平均录音时长
  double _getAverageDuration() {
    if (_records.isEmpty) return 0;
    return _getTotalDuration() / _records.length;
  }

  /// 获取标签统计
  Map<String, int> _getTagStatistics() {
    final tagCount = <String, int>{};
    for (var record in _records) {
      for (var tag in record.tags) {
        tagCount[tag] = (tagCount[tag] ?? 0) + 1;
      }
    }
    return tagCount;
  }

  /// 获取收藏记录数
  int _getFavoriteCount() {
    return _records.where((r) => r.isFavorite).length;
  }

  /// 获取本周记录数
  int _getThisWeekCount() {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    return _records.where((r) => r.createdAt.isAfter(weekAgo)).length;
  }

  /// 获取本月记录数
  int _getThisMonthCount() {
    final now = DateTime.now();
    final monthAgo = DateTime(now.year, now.month - 1, now.day);
    return _records.where((r) => r.createdAt.isAfter(monthAgo)).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('统计信息'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppTheme.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStatistics,
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.paddingM),
                children: [
                  // 总体统计
                  _buildStatisticCard(
                    '总体统计',
                    [
                      _buildStatRow('总记录数', '${_records.length}'),
                      _buildStatRow(
                        '总时长',
                        format_utils.AudioUtils.formatDuration(
                            _getTotalDuration()),
                      ),
                      _buildStatRow(
                        '总字数',
                        '${_records.fold(0, (sum, r) => sum + r.text.length)} 字',
                      ),
                      _buildStatRow(
                        '平均长度',
                        '${_getAverageLength().toStringAsFixed(1)} 字',
                      ),
                      _buildStatRow(
                        '平均时长',
                        format_utils.AudioUtils.formatDuration(
                          _getAverageDuration(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.paddingL),

                  // 时间统计
                  _buildStatisticCard(
                    '时间统计',
                    [
                      _buildStatRow('本周记录', '${_getThisWeekCount()}'),
                      _buildStatRow('本月记录', '${_getThisMonthCount()}'),
                      _buildStatRow('总记录', '${_records.length}'),
                    ],
                  ),
                  const SizedBox(height: AppTheme.paddingL),

                  // 标签统计
                  _buildTagStatistics(),
                  const SizedBox(height: AppTheme.paddingL),

                  // 其他统计
                  _buildStatisticCard(
                    '其他',
                    [
                      _buildStatRow('收藏数', '${_getFavoriteCount()}'),
                      _buildStatRow(
                        '收藏率',
                        '${(_records.isEmpty ? 0 : (_getFavoriteCount() / _records.length * 100).toStringAsFixed(1))}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.paddingL),
                ],
              ),
            ),
    );
  }

  Widget _buildStatisticCard(String title, List<Widget> children) {
    return Card(
      color: AppTheme.lightGray,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppTheme.primaryPink,
                  ),
            ),
            const SizedBox(height: AppTheme.paddingM),
            ...children
                .expand((child) =>
                    [child, const SizedBox(height: AppTheme.paddingS)])
                .toList()
                .dropLast(1),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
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

  Widget _buildTagStatistics() {
    final tagStats = _getTagStatistics();
    if (tagStats.isEmpty) {
      return _buildStatisticCard('标签统计', [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTheme.paddingM),
          child: Text(
            '暂无标签',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.darkGray,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ),
      ]);
    }

    // 按数量排序
    final sortedTags = tagStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _buildStatisticCard(
      '标签统计',
      sortedTags
          .map((entry) => _buildStatRow('${entry.key}', '${entry.value} 条'))
          .toList(),
    );
  }
}

extension on List<Widget> {
  List<Widget> dropLast(int count) {
    return sublist(0, length - count);
  }
}
