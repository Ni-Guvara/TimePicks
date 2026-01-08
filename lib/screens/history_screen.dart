import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/record_model.dart';
import '../services/record_service.dart';
import '../theme/app_theme.dart';
import '../widgets/record_card.dart';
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
        _filteredRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('加载记录失败: $e');
    }
  }

  void _searchRecords() {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) {
      setState(() => _filteredRecords = _records);
    } else {
      setState(() {
        _filteredRecords = _records
            .where((record) =>
                record.text.toLowerCase().contains(query) ||
                format_utils.DateTimeUtils.formatDateTime(record.createdAt)
                    .toLowerCase()
                    .contains(query))
            .toList();
      });
    }
  }

  Map<String, List<RecordModel>> _groupByDate(List<RecordModel> records) {
    final Map<String, List<RecordModel>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final record in records) {
      final recordDate =
          DateTime(record.createdAt.year, record.createdAt.month, record.createdAt.day);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('历史记录'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppTheme.white,
      ),
      body: Column(
        children: [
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
              onChanged: (_) => setState(() {}),
            ),
          ),

          // 记录列表
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredRecords.isEmpty
                    ? Center(
                        child: Text(
                          _searchController.text.isEmpty ? '还没有记录' : '没有找到匹配的记录',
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
                                style:
                                    Theme.of(context).textTheme.titleLarge,
                              ),
                            );
                          } else {
                            return Column(
                              children: [
                                ...List.generate(
                                  groupRecords.length,
                                  (idx) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppTheme.paddingM,
                                    ),
                                    child: RecordCard(
                                      record: groupRecords[idx],
                                      isFavorited:
                                          _favoriteIds.contains(groupRecords[idx].id),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                DetailScreen(
                                              record: groupRecords[idx],
                                            ),
                                          ),
                                        ).then((_) => _loadRecords());
                                      },
                                      onFavorite: () =>
                                          _toggleFavorite(groupRecords[idx].id),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
