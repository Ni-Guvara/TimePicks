import 'package:flutter/material.dart';
import '../models/record_model.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart' as format_utils;

class RecordCard extends StatefulWidget {
  final RecordModel record;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;
  final bool isFavorited;

  const RecordCard({
    super.key,
    required this.record,
    required this.onTap,
    this.onFavorite,
    this.isFavorited = false,
  });

  @override
  State<RecordCard> createState() => _RecordCardState();
}

class _RecordCardState extends State<RecordCard> {
  late bool _isFavorited;

  @override
  void initState() {
    super.initState();
    _isFavorited = widget.isFavorited;
  }

  @override
  Widget build(BuildContext context) {
    // 生成自动标题（如果没有）
    String title;
    if (widget.record.text.isNotEmpty) {
      // 先取首行、再取首句
      final firstLine = widget.record.text.split('\n').first;
      final firstSentence = firstLine.split('。').first;
      final source =
          (firstSentence.isNotEmpty ? firstSentence : widget.record.text)
              .trim();

      const maxTitleLength = 20;
      title = source.length > maxTitleLength
          ? source.substring(0, maxTitleLength)
          : source;
    } else {
      title = '无标题';
    }

    final summary = widget.record.text.length > 40
        ? '${widget.record.text.substring(0, 40)}...'
        : widget.record.text;

    return GestureDetector(
      onTap: widget.onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.paddingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 标题和操作行
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // 收藏按钮
                  MouseRegion(
                    onEnter: (_) {},
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _isFavorited = !_isFavorited);
                        widget.onFavorite?.call();
                      },
                      child: Icon(
                        _isFavorited ? Icons.star : Icons.star_border,
                        color: _isFavorited
                            ? AppTheme.warningOrange
                            : AppTheme.darkGray,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.paddingS),
              // 摘要（2行）
              Text(
                summary,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppTheme.paddingS),
              // 时间和时长
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    format_utils.DateTimeUtils.formatDateTime(
                        widget.record.createdAt),
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppTheme.darkGray),
                  ),
                  Text(
                    format_utils.AudioUtils.formatDuration(
                        widget.record.duration),
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppTheme.primaryPink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
