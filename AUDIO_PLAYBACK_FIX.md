# 音频播放功能修复 - 完成

## 问题
记录卡片里的录频播放不了。

## 根因
DetailScreen 中的 `_playAudio()` 方法只是模拟实现，并没有真正的音频播放功能。

**原始代码:**
```dart
Future<void> _playAudio() async {
  setState(() => _isPlaying = !_isPlaying);
  if (_isPlaying) {
    _showSnackBar('播放中...');
    // 实际应用中这里应该使用真实的音频播放器
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _isPlaying = false);
  }
}
```

这个方法只显示一条消息，然后立即关闭播放状态，并没有真正播放音频。

## 解决方案

### 1. 添加音频播放库
在 `pubspec.yaml` 中添加 `just_audio` 库:
```yaml
dependencies:
  just_audio: ^0.9.30
```

### 2. 创建 AudioPlaybackService
新文件: [lib/services/audio_playback_service.dart](lib/services/audio_playback_service.dart)

**主要功能:**
- `playAudio(String filePath)` - 播放音频文件
- `pauseAudio()` - 暂停播放
- `resumeAudio()` - 继续播放
- `stopAudio()` - 停止播放
- `seek(Duration position)` - 跳转到指定位置
- `positionStream` - 播放位置流
- `playerStateStream` - 播放状态流

### 3. 修改 DetailScreen

#### 添加导入
```dart
import 'dart:async';
import '../services/audio_playback_service.dart';
import 'package:just_audio/just_audio.dart';
```

#### 添加状态变量
```dart
late AudioPlaybackService _audioPlaybackService;
StreamSubscription? _positionSubscription;
StreamSubscription? _playerStateSubscription;
StreamSubscription? _durationSubscription;
```

#### 初始化服务
```dart
Future<void> _initializeAudioPlayback() async {
  await _audioPlaybackService.initialize();
  
  // 监听播放状态
  _playerStateSubscription = 
      _audioPlaybackService.playerStateStream.listen((playerState) {
    if (mounted) {
      setState(() {
        _isPlaying = playerState.playing;
        if (playerState.processingState == ProcessingState.completed) {
          _isPlaying = false;
          _playbackPosition = 0.0;
        }
      });
    }
  });
  
  // 监听播放位置
  _positionSubscription = 
      _audioPlaybackService.positionStream.listen((position) {
    if (mounted) {
      final duration = _audioPlaybackService.duration;
      if (duration.inMilliseconds > 0) {
        setState(() {
          _playbackPosition = 
              position.inMilliseconds / duration.inMilliseconds;
          _playbackPosition = _playbackPosition.clamp(0.0, 1.0);
        });
      }
    }
  });
}
```

#### 实现播放控制
```dart
Future<void> _playAudio() async {
  try {
    if (widget.record.audioPath == null || widget.record.audioPath!.isEmpty) {
      _showErrorSnackBar('音频文件不存在');
      return;
    }

    if (_isPlaying) {
      await _audioPlaybackService.pauseAudio();
      setState(() => _isPlaying = false);
    } else {
      if (_playbackPosition == 0.0 || _playbackPosition >= 0.99) {
        await _audioPlaybackService.playAudio(widget.record.audioPath!);
      } else {
        await _audioPlaybackService.resumeAudio();
      }
      setState(() => _isPlaying = true);
    }
  } catch (e) {
    _showErrorSnackBar('播放失败: $e');
    setState(() => _isPlaying = false);
  }
}
```

#### 添加进度条拖拽
```dart
Future<void> _onSliderChanged(double value) async {
  try {
    final durationMs = (widget.record.duration * 1000).toInt();
    final seekMs = (durationMs * value).toInt();
    final seekDuration = Duration(milliseconds: seekMs);
    await _audioPlaybackService.seek(seekDuration);
  } catch (e) {
    debugPrint('[DetailScreen] 跳转失败: $e');
  }
}
```

#### 更新 UI - 进度条
从静态 LinearProgressIndicator 改为可交互的 Slider:
```dart
Slider(
  value: _playbackPosition,
  onChanged: (value) {
    setState(() => _playbackPosition = value);
    _onSliderChanged(value);
  },
  activeColor: AppTheme.primaryPink,
  inactiveColor: AppTheme.gray,
  divisions: 100,
  label: format_utils.AudioUtils.formatDuration(
    widget.record.duration * _playbackPosition,
  ),
),
```

## 工作流程

```
用户点击播放按钮
        ↓
_playAudio() 检查音频文件是否存在
        ↓
调用 AudioPlaybackService.playAudio(audioPath)
        ↓
just_audio 开始播放
        ↓
playerStateStream 监听播放状态
        ↓
positionStream 监听播放位置
        ↓
UI 实时更新播放进度和时间
        ↓
用户可以拖拽 Slider 跳转
        ↓
播放完成时自动停止
```

## 特性

### 播放控制
- ▶️ **播放** - 从当前位置播放
- ⏸️ **暂停** - 暂停播放，保留位置
- ⏹️ **停止** - 完全停止（隐含）

### 进度条
- 📊 **实时进度显示** - Slider 动态更新
- 🎚️ **可交互进度条** - 用户可拖拽跳转
- ⏱️ **时间显示** - 当前时间 / 总时长

### 自动处理
- 🔄 **播放完成自动重置** - 播放完后重置位置到 0
- 📍 **位置约束** - 防止进度条超过 1.0
- ❌ **错误处理** - 播放失败显示错误信息

## 相关文件

- **服务**: [lib/services/audio_playback_service.dart](lib/services/audio_playback_service.dart)
- **UI**: [lib/screens/detail_screen.dart](lib/screens/detail_screen.dart)
- **依赖**: [pubspec.yaml](pubspec.yaml)

## 依赖库

```yaml
just_audio: ^0.9.30
```

**支持格式:** m4a, mp3, wav, ogg, opus, flac

**支持平台:** Android, iOS, Web, macOS, Windows, Linux

## 测试步骤

1. 打开应用，进入历史记录列表
2. 点击任何记录卡片进入详情页
3. 查看音频播放器卡片（应显示播放/暂停按钮和进度条）
4. 点击播放按钮，应该听到音频播放
5. 拖拽进度条，应该能跳转到不同位置
6. 点击暂停按钮，应该暂停播放
7. 再次点击播放，应该从暂停位置继续

## 限制与已知问题

- 仅支持 audioPath 不为 null 的记录
- 播放速度目前固定为 1.0x（后续可添加速度控制）
- 不支持循环播放（后续可添加）

## 后续优化

- [ ] 添加播放速度控制（0.5x, 1x, 1.5x, 2x）
- [ ] 添加循环播放选项
- [ ] 保存播放位置历史
- [ ] 添加音量控制
- [ ] 支持后台播放
- [ ] 锁屏播放控制
