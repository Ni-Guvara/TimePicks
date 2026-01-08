import 'package:intl/intl.dart';

class DateTimeUtils {
  // 格式化为可读的日期时间
  static String formatDateTime(DateTime dateTime) {
    final formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
    return formatter.format(dateTime);
  }

  // 格式化为相对时间（如"2小时前"）
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return '刚刚';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}分钟前';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}小时前';
    } else if (difference.inDays < 30) {
      return '${difference.inDays}天前';
    } else {
      return formatDateTime(dateTime);
    }
  }

  // 格式化为短日期（如"01-15"）
  static String formatShortDate(DateTime dateTime) {
    final formatter = DateFormat('MM-dd');
    return formatter.format(dateTime);
  }
}

class AudioUtils {
  // 格式化音频时长（秒 -> HH:MM:SS）
  static String formatDuration(double seconds) {
    final duration = Duration(seconds: seconds.toInt());
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final secs = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
  }

  // 格式化为易读的时长（如"5分钟12秒"）
  static String formatDurationReadable(double seconds) {
    final duration = Duration(seconds: seconds.toInt());
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final secs = duration.inSeconds.remainder(60);

    final parts = <String>[];
    if (hours > 0) parts.add('$hours小时');
    if (minutes > 0) parts.add('$minutes分钟');
    if (secs > 0) parts.add('$secs秒');

    return parts.isNotEmpty ? parts.join(' ') : '0秒';
  }
}

class TextUtils {
  // 限制文本长度
  static String truncate(String text, int length) {
    if (text.length > length) {
      return '${text.substring(0, length)}...';
    }
    return text;
  }

  // 计算文本行数
  static int getLineCount(String text) {
    return '\n'.allMatches(text).length + 1;
  }
}
