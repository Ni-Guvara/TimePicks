class RecordModel {
  final String id;
  String title; // 标题
  String text; // 内容（识别的文本）
  final String? audioPath; // 原始音频文件路径
  final DateTime createdAt;
  final DateTime? updatedAt;
  final double duration; // 秒数
  List<String> tags; // 标签列表
  bool isFavorite; // 是否收藏

  RecordModel({
    required this.id,
    this.title = '',
    required this.text,
    this.audioPath,
    required this.createdAt,
    this.updatedAt,
    required this.duration,
    this.tags = const [],
    this.isFavorite = false,
  });

  // 转换为Map用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'text': text,
      'audioPath': audioPath,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'duration': duration,
      'tags': tags.join(','), // 标签用逗号分隔存储
      'isFavorite': isFavorite ? 1 : 0, // SQLite中用0/1存储布尔值
    };
  }

  // 从Map恢复
  factory RecordModel.fromMap(Map<String, dynamic> map) {
    return RecordModel(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      text: map['text'] as String,
      audioPath: map['audioPath'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
          : null,
      duration: (map['duration'] as num).toDouble(),
      tags: (map['tags'] as String? ?? '').isEmpty
          ? []
          : (map['tags'] as String).split(','),
      // 安全处理 isFavorite：只有当明确为 1 时才为 true
      isFavorite: (map['isFavorite'] as int?) == 1,
    );
  }

  // 复制方法用于编辑
  RecordModel copyWith({
    String? id,
    String? title,
    String? text,
    String? audioPath,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? duration,
    List<String>? tags,
    bool? isFavorite,
  }) {
    return RecordModel(
      id: id ?? this.id,
      title: title ?? this.title,
      text: text ?? this.text,
      audioPath: audioPath ?? this.audioPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      duration: duration ?? this.duration,
      tags: tags ?? this.tags,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
