class RecordModel {
  final String id;
  final String text;
  final String? audioPath; // 原始音频文件路径
  final DateTime createdAt;
  final DateTime? updatedAt;
  final double duration; // 秒数

  RecordModel({
    required this.id,
    required this.text,
    this.audioPath,
    required this.createdAt,
    this.updatedAt,
    required this.duration,
  });

  // 转换为Map用于数据库存储
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'audioPath': audioPath,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'duration': duration,
    };
  }

  // 从Map恢复
  factory RecordModel.fromMap(Map<String, dynamic> map) {
    return RecordModel(
      id: map['id'] as String,
      text: map['text'] as String,
      audioPath: map['audioPath'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: map['updatedAt'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
          : null,
      duration: (map['duration'] as num).toDouble(),
    );
  }

  // 复制方法用于编辑
  RecordModel copyWith({
    String? id,
    String? text,
    String? audioPath,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? duration,
  }) {
    return RecordModel(
      id: id ?? this.id,
      text: text ?? this.text,
      audioPath: audioPath ?? this.audioPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      duration: duration ?? this.duration,
    );
  }
}
