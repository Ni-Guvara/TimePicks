# 百度STT 多语言支持指南

## 功能概述

ReadCore 现在支持使用百度语音转文字（STT）API 识别**中文、英文和中英混合语音**。

## 支持的语言模式

| 模式             | 代码    | 说明                             | dev_pid |
| ---------------- | ------- | -------------------------------- | ------- |
| 自动检测（推荐） | `auto`  | 自动识别中文或英文，支持中英混合 | 1536    |
| 简体中文         | `zh_CN` | 仅识别中文                       | 1537    |
| 英文             | `en_US` | 仅识别英文                       | 1536    |

## 使用方式

### 方式1：程序初始化时设置（main.dart）

```dart
// 默认为自动检测模式
await recordService.initialize(
  apiKey: 'YOUR_API_KEY',
  secretKey: 'YOUR_SECRET_KEY',
  language: 'auto', // 'zh_CN' | 'en_US' | 'auto'
);
```

### 方式2：在设置屏幕中切换语言

1. 打开应用底部导航栏的**设置**标签
2. 在**语音识别设置**中点击**识别语言**
3. 选择所需的语言模式：
   - **自动检测 (中英混合)** - 推荐使用，支持同时识别中文和英文
   - **简体中文** - 仅识别中文语音
   - **English** - 仅识别英文语音

### 方式3：程序中动态切换

```dart
// 在任何地方切换语言
RecordService().setRecognitionLanguage('en_US');
RecordService().setRecognitionLanguage('zh_CN');
RecordService().setRecognitionLanguage('auto');

// 获取当前语言
String currentLang = RecordService().recognitionLanguage;
```

## 技术实现细节

### BaiduSpeechService 类

**新增属性：**
- `_language`: 当前选择的语言模式
- `currentLanguage` (getter): 获取当前语言

**新增方法：**
- `setLanguage(String language)`: 设置语言模式
- `_getDevPid()`: 根据语言返回对应的 Baidu dev_pid

**修改：**
- `initialize()` 现在接受可选的 `language` 参数
- `_callBaiduSpeechApi()` 使用动态 dev_pid 而非硬编码

### RecordService 类

**新增方法：**
- `setRecognitionLanguage(String language)`: 切换识别语言
- `recognitionLanguage` (getter): 获取当前语言

**修改：**
- `initialize()` 现在接受可选的 `language` 参数

### SettingsScreen 类

**新增：**
- 与 RecordService 集成以获取/设置语言
- 改进的语言选择对话框
  - 显示每个选项的详细说明
  - 实时切换语言设置
  - 显示用户友好的语言名称

## 使用场景

### 场景1：双语用户（推荐）
使用**自动检测**模式，可以识别中文或英文，甚至中英混合的语音。

```dart
recordService.initialize(
  apiKey: 'xxx',
  secretKey: 'xxx',
  language: 'auto', // ✅ 推荐
);
```

### 场景2：纯中文用户
切换到**简体中文**模式以优化中文识别准确度。

```dart
recordService.setRecognitionLanguage('zh_CN');
```

### 场景3：纯英文用户
使用**英文**模式识别英文语音。

```dart
recordService.setRecognitionLanguage('en_US');
```

## 调试信息

启用语言设置后，控制台将输出相关调试信息：

```
[BaiduSTT] 初始化百度语音识别服务...
[BaiduSTT] 语言已切换为: auto
[BaiduSTT] 初始化完成 (语言: auto)
[BaiduSTT] 当前语言: auto (dev_pid: 1536)
```

## 常见问题

### Q: 自动检测模式可以识别中英混合吗？
**A:** 是的，`auto` 模式使用 dev_pid=1536，可以识别普通话和英文混合语音。

### Q: 如果我只需要中文识别，应该选择哪个模式？
**A:** 选择**简体中文**（`zh_CN`）模式，它使用专门的中文搜索模型（dev_pid=1537），识别准确度更高。

### Q: 语言设置会被保存吗？
**A:** 当前版本在应用重启时会重置为初始化时的设置。如需持久化存储，可集成 `shared_preferences` 包。

### Q: 如何切换回默认语言？
**A:** 在设置屏幕中重新选择所需语言，或重启应用。

## 相关代码文件

- **核心服务：** [lib/services/baidu_speech_service.dart](lib/services/baidu_speech_service.dart)
- **业务逻辑：** [lib/services/record_service.dart](lib/services/record_service.dart)
- **UI设置：** [lib/screens/settings_screen.dart](lib/screens/settings_screen.dart)
- **主入口：** [lib/main.dart](lib/main.dart)

## 后续改进

- [ ] 集成 `shared_preferences` 持久化用户语言偏好
- [ ] 添加每条记录的语言标签
- [ ] 支持更多语言（日语、西班牙语等）
- [ ] 实时语言检测反馈
