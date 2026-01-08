# ReadCore - 项目架构与实现文档

## 概述

ReadCore 是一个基于 Flutter 的**语音转文字随记 App**，提供点击麦克风 → 语音转文字 → 自动保存的核心工作流。

**技术栈：**
- Flutter 3.22 (Stable)
- Dart 3.4
- SQLite (本地存储)
- 无后端、无账号系统

---

## 项目结构

```
lib/
├── main.dart                          # 应用入口
├── models/
│   └── record_model.dart              # 数据模型：RecordModel
├── services/
│   ├── record_service.dart            # 业务逻辑层（总调度）
│   ├── database_service.dart          # 数据库服务
│   ├── audio_recording_service.dart   # 音频录制服务
│   └── speech_to_text_service.dart    # 语音识别服务
├── screens/
│   ├── home_screen.dart               # 主列表页面
│   ├── recording_screen.dart          # 录音页面
│   └── edit_screen.dart               # 编辑页面
├── widgets/                           # 自定义组件（扩展用）
└── utils/
    └── format_utils.dart              # 工具函数：时间、音频、文本格式化
```

---

## 核心模块设计

### 1️⃣ 数据模型 (`RecordModel`)

```dart
RecordModel {
  String id              // 唯一标识
  String text            // 转文后的文字
  String? audioPath      // 音频文件路径
  DateTime createdAt     // 创建时间
  DateTime? updatedAt    // 更新时间
  double duration        // 录音时长（秒）
}
```

**关键方法：**
- `toMap()` / `fromMap()` - 数据库序列化
- `copyWith()` - 不可变数据更新

---

### 2️⃣ 数据库层 (`DatabaseService`)

**单例模式** - 全应用共享一个数据库实例

**主要接口：**
```dart
// 基础 CRUD
insertRecord(RecordModel record)
getRecordById(String id)
updateRecord(RecordModel record)
deleteRecord(String id)
getAllRecords()                    // 按创建时间倒序

// 高级功能
searchRecords(String query)        // 模糊搜索
getStatistics()                    // 统计：总数、总时长
deleteAllRecords()                 // 清空全部
```

**数据库表结构：**
```sql
CREATE TABLE records (
  id TEXT PRIMARY KEY,
  text TEXT NOT NULL,
  audioPath TEXT,
  createdAt INTEGER NOT NULL,      -- 毫秒时间戳
  updatedAt INTEGER,
  duration REAL NOT NULL           -- 秒数
)
```

---

### 3️⃣ 音频服务 (`AudioRecordingService`)

**职责：** 
- 管理麦克风录音生命周期
- 保存音频文件到本地存储

**关键方法：**
```dart
hasPermission()                    // 检查权限
startRecording()                   // 开始 → 返回文件路径
stopRecording()                    // 结束 → 返回 RecordingResult
dispose()                          // 清理资源
```

**RecordingResult：**
```dart
RecordingResult {
  String filePath        // 保存的 WAV 文件路径
  double duration        // 录音总时长
}
```

---

### 4️⃣ 语音识别服务 (`SpeechToTextService`)

**职责：**
- 集成系统语音识别（Windows 原生 API）
- 支持中文简体（zh_CN）

**关键方法：**
```dart
initialize()                       // 初始化引擎
startListening()                   // 开始监听 → 返回识别文字
stopListening()                    // 停止 → 返回最终文字
cancel()                           // 取消识别
getSupportedLanguages()            // 获取支持的语言列表
```

---

### 5️⃣ 业务逻辑层 (`RecordService`)

**单例 + 三层服务聚合**

协调 `AudioRecordingService` + `SpeechToTextService` + `DatabaseService`

**核心流程：**
```
startRecording()
    ↓
stopRecordingAndTranscribe()
    ├─ 停止音频录制
    ├─ 语音识别转文字
    └─ 保存到数据库
```

**公共接口：**
```dart
initialize()                       // 初始化所有子服务
startRecording()
stopRecordingAndTranscribe()
getAllRecords()
updateRecord(RecordModel)
deleteRecord(String id)
searchRecords(String query)
getStatistics()
dispose()
```

---

## UI 层架构

### HomeScreen（主列表）
- 显示所有记录（按创建时间倒序）
- 搜索框（模糊匹配）
- 记录卡片：标题预览 + 相对时间 + 时长
- 长按菜单：编辑、删除
- 点击展示详情对话框
- 浮动按钮：新建录音

### RecordingScreen（录音页）
- 大麦克风按钮 + 按钮切换（开始/结束）
- 实时计时器显示
- 识别结果实时展示
- PopScope：禁止返回（除非确认）
- 录音完成后自动返回

### EditScreen（编辑页）
- 显示记录元数据（创建时间、时长）
- 可编辑文本区域
- 字符计数器
- 保存按钮（仅在有改动时启用）
- 返回时传回更新的 RecordModel

---

## 数据流

```
HomeScreen 主列表
    ↓
点击"新建录音"
    ↓
RecordingScreen（长按麦克风开始录音）
    ├─ AudioRecordingService.startRecording()
    ├─ SpeechToTextService.startListening()
    └─ 实时显示识别文字
    ↓
松开/点击"结束"
    ├─ RecordingService.stopRecordingAndTranscribe()
    ├─ DatabaseService.insertRecord()
    └─ 返回 HomeScreen（true 表示新增成功）
    ↓
HomeScreen 重载数据 loadRecords()
    ↓
点击记录卡片 → 展示详情对话框
点击"编辑" → EditScreen
    ├─ 修改文字内容
    ├─ 保存时调用 RecordService.updateRecord()
    └─ 返回 HomeScreen（更新的 RecordModel）
点击"删除" → 确认后调用 RecordService.deleteRecord()
```

---

## 工具函数 (`FormatUtils`)

### DateTimeUtils
```dart
formatDateTime(DateTime)           // "2026-01-08 14:30:45"
formatRelativeTime(DateTime)       // "2小时前"
formatShortDate(DateTime)          // "01-08"
```

### AudioUtils
```dart
formatDuration(double seconds)     // "02:35"（MM:SS）
formatDurationReadable(double)     // "2分钟35秒"
```

### TextUtils
```dart
truncate(String, int)              // "长文字..."（截断）
getLineCount(String)               // 计算行数
```

---

## 依赖清单

```yaml
# UI & State Management
cupertino_icons: ^1.0.6
provider: ^6.1.0                  # 状态管理

# Audio
record: ^5.0.0                    # 录音

# Speech Recognition
speech_to_text: ^7.0.0            # 语音转文字

# Database
sqflite: ^2.3.0                   # SQLite
path: ^1.8.0
path_provider: ^2.1.1             # 文件路径

# Utilities
intl: ^0.19.0                     # 国际化格式化
uuid: ^4.0.0                      # 生成唯一ID
file: ^7.0.0                      # 文件操作
```

---

## 初始化流程

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final recordService = RecordService();
  await recordService.initialize();  // ← 初始化语音识别
  
  runApp(MyApp(recordService: recordService));
}
```

使用 `Provider` 将 `RecordService` 注入整个应用。

---

## MVP 功能检查清单

- [x] 录音界面 + 麦克风按钮
- [x] 语音转文字
- [x] 自动保存本地
- [x] 记录列表展示
- [x] 记录编辑
- [x] 记录删除
- [x] 搜索功能
- [ ] 数据导出（后续）

---

## 常见问题与扩展

### Q: 如何添加新功能？

**播放音频录音：**
```dart
// services/audio_playback_service.dart
import 'package:just_audio/just_audio.dart';

class AudioPlaybackService {
  final _player = AudioPlayer();
  
  Future<void> play(String audioPath) async {
    await _player.setFilePath(audioPath);
    await _player.play();
  }
}
```

**数据导出为 PDF：**
```dart
// 在 RecordService 中添加
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> exportToPdf(RecordModel record) async {
  // 生成 PDF 逻辑
}
```

### Q: 如何实现云同步？

在 `RecordService` 中添加：
```dart
class CloudSyncService {
  Future<void> syncToCloud(RecordModel record) async {
    // 调用后端 API
  }
}
```

### Q: 如何支持多语言？

使用 `intl` + `GetX` 或 `EasyLocalization`：
```dart
// pubspec.yaml
easy_localization: ^5.1.0

// 配置语言文件
assets/translations/zh_CN.json
assets/translations/en_US.json
```

---

## 编译与运行

```bash
# 获取依赖
flutter pub get

# 代码分析
flutter analyze

# 格式化代码
dart format lib/

# 编译（Windows）
flutter build windows

# 运行（开发）
flutter run
```

---

## 备注

- 所有服务均采用 **单例模式** 确保全应用一致性
- 使用 **Provider** 进行依赖注入和状态管理
- 数据库操作采用异步模式（`Future`）
- UI 使用 Material Design 3
- 代码格式遵循 Google Dart 风格指南

---

**版本：** v1.0.0 (MVP)
**最后更新：** 2026-01-08
