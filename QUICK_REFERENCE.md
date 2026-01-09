# 核心改动快速参考

## 前端：绿圈进度显示

### 修改文件
[lib/screens/recording_screen.dart](lib/screens/recording_screen.dart)

### 关键改动

#### 1. 添加最大时长常量（第 18 行）
```dart
static const int _maxRecordingDuration = 60; // 最大录音时长60秒
```

#### 2. 添加自动停止方法（第 67-74 行）
```dart
Future<void> _autoStopRecording() async {
  // 当到达60秒时自动停止
  if (_isRecording && _recordingStartTime != null) {
    final elapsed = DateTime.now().difference(_recordingStartTime!).inSeconds;
    if (elapsed >= _maxRecordingDuration) {
      await _stopRecording();
    }
  }
}
```

#### 3. 绿色进度圆显示（第 154-197 行）
```dart
if (_isRecording && _recordingStartTime != null)
  StreamBuilder<int>(
    stream: _timerStream(),
    builder: (context, snapshot) {
      final elapsed = snapshot.data ?? 0;
      final progress = (elapsed / _maxRecordingDuration).clamp(0.0, 1.0);
      
      // 自动停止检查
      if (elapsed >= _maxRecordingDuration && _isRecording) {
        Future.microtask(() => _autoStopRecording());
      }
      
      return Stack(
        children: [
          // 绿→红渐变的圆形进度条
          CircularProgressIndicator(
            value: progress,
            valueColor: AlwaysStoppedAnimation<Color>(
              Color.lerp(Colors.green, Colors.red, progress)!,
            ),
          ),
          // 中间的麦克风图标
          Icon(Icons.mic, size: 100),
        ],
      );
    },
  )
```

#### 4. 取消录音时调用新方法（第 145 行）
```dart
if (confirmed && context.mounted) {
  _recordService.cancelRecording();  // ← 新增
  Navigator.pop(context);
}
```

---

## 后端：语音识别和文件保存

### 修改的关键文件

#### 1. `lib/services/speech_to_text_service.dart`
**问题**：原来的 `startListening()` 不会等待实际识别完成，导致录音停止时无法获取结果。

**解决**：使用 `Completer<String>` 正确等待识别完成。

```dart
import 'dart:async';  // ← 新增

class SpeechToTextService {
  late Completer<String> _recognitionCompleter;  // ← 新增
  
  Future<String> startListening({Duration timeout = const Duration(seconds: 61)}) async {
    _recognitionCompleter = Completer<String>();  // ← 新增：重置完成器
    
    await _speechToText.listen(
      onResult: (result) {
        _lastWords = result.recognizedWords;
      },
      localeId: 'zh_CN',
    );

    // ← 新增：等待完成或超时
    try {
      final result = await _recognitionCompleter.future.timeout(timeout);
      return result;
    } on TimeoutException {
      return _lastWords;
    }
  }

  Future<String> stopListening() async {
    await _speechToText.stop();
    
    // ← 新增：完成 Future
    if (!_recognitionCompleter.isCompleted) {
      _recognitionCompleter.complete(_lastWords);
    }
    
    return _lastWords;
  }

  void cancel() {
    _speechToText.cancel();
    if (!_recognitionCompleter.isCompleted) {  // ← 修改：检查状态
      _recognitionCompleter.complete('');
    }
  }
}
```

#### 2. `lib/services/record_service.dart`

**改动 1**：startRecording() 中同时启动语音识别
```dart
Future<bool> startRecording() async {
  final audioPath = await _audioRecordingService.startRecording();
  if (audioPath == null) return false;

  await _speechToTextService.startListening();  // ← 新增

  _currentRecordingId = const Uuid().v4();
  return true;
}
```

**改动 2**：stopRecordingAndTranscribe() 中调用 stopListening()
```dart
Future<RecordModel?> stopRecordingAndTranscribe() async {
  final recordingResult = await _audioRecordingService.stopRecording();
  if (recordingResult == null || _currentRecordingId == null) return null;

  // ← 修改：从 startListening() 改为 stopListening()
  final text = await _speechToTextService.stopListening();

  if (text.isEmpty) return null;

  final record = RecordModel(
    id: _currentRecordingId!,
    text: text,
    audioPath: recordingResult.filePath,  // ← 文件已由 AudioRecordingService 保存
    createdAt: DateTime.now(),
    duration: recordingResult.duration,
  );

  await _databaseService.insertRecord(record);  // ← 保存到数据库
  _currentRecordingId = null;
  return record;
}
```

**改动 3**：新增 cancelRecording() 方法
```dart
void cancelRecording() {
  _speechToTextService.cancel();
  _currentRecordingId = null;
}
```

#### 3. `lib/services/audio_recording_service.dart`
**无改动**（已包含以下功能）：
- ✅ 自动保存音频到应用文档目录（文件名：`recording_{UUID}.m4a`）
- ✅ 返回文件路径和时长

---

## 数据流图

```
录音开始 (长按)
    ↓
startRecording()
    ├─ 启动录音（音频保存到: AppDocDir/recording_{UUID}.m4a）
    └─ 启动语音识别（等待中...）
    ↓
显示绿圈进度 (0-60秒)
    ├─ 颜色：绿 → 红
    └─ 自动停止检查：elapsed >= 60s ?
    ↓
停止 (松开 或 60秒自动)
    ↓
stopRecordingAndTranscribe()
    ├─ 停止录音（文件已保存）
    ├─ 停止语音识别（等待识别结果）
    └─ 获取识别文本
    ↓
创建 RecordModel
    ├─ id: UUID
    ├─ text: 识别结果
    ├─ audioPath: AppDocDir/.../recording_{UUID}.m4a
    ├─ duration: 秒数
    └─ createdAt: 时间戳
    ↓
insertRecord()
    └─ 保存到 SQLite 数据库
    ↓
返回上一屏幕
```

---

## 关键概念

### Completer 机制
```dart
// 创建
final completer = Completer<String>();

// 异步操作结束时完成
completer.complete('结果');

// 等待完成
final result = await completer.future;
```

### 颜色渐变
```dart
// 从绿色 (progress=0) 到红色 (progress=1)
Color.lerp(Colors.green, Colors.red, progress)!
```

### StreamBuilder 实时更新
```dart
StreamBuilder<int>(
  stream: _timerStream(),  // 每秒产生一个值
  builder: (context, snapshot) {
    final elapsed = snapshot.data ?? 0;  // 当前秒数
    // UI 会自动更新
  },
)
```

---

## 调试提示

### 检查录音文件是否保存
```dart
// 在 AudioRecordingService.stopRecording() 后添加
debugPrint('Recording saved to: ${recordingResult.filePath}');

// 检查文件是否存在
File(recordingResult.filePath).exists().then((exists) {
  debugPrint('File exists: $exists');
});
```

### 检查语音识别是否工作
```dart
// 在 stopListening() 后添加
debugPrint('Recognized text: $_lastWords');
```

### 检查数据库保存
```dart
// 在 insertRecord() 后查询
final records = await _databaseService.getAllRecords();
debugPrint('Total records: ${records.length}');
records.forEach((r) {
  debugPrint('ID: ${r.id}, Text: ${r.text}, Path: ${r.audioPath}');
});
```

---

## 测试清单

- [ ] 长按麦克风按钮，绿圈出现
- [ ] 绿圈从 0% 逐渐填充到 100%（应耗时 60 秒）
- [ ] 圆形颜色从绿色渐变为红色
- [ ] 显示"已录音 X秒"和"还可录音 Y秒"
- [ ] 60 秒时自动停止录音
- [ ] 松开按钮立即停止
- [ ] 停止后显示识别结果
- [ ] 数据库中有新的记录
- [ ] 应用文档目录中有新的 m4a 文件
- [ ] 放弃录音对话框能正确取消操作
