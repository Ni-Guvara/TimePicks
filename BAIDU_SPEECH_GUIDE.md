# 百度语音识别集成指南

## 概览

应用已集成**百度语音识别** (Baidu Speech Recognition)，这是一个更适合国内用户和无Google Play系统的解决方案。

## 快速开始

### 1. 注册百度AI服务

访问 https://ai.baidu.com/ 并按以下步骤操作：

1. 用手机号或邮箱注册账号
2. 实名认证（使用身份证）
3. 进入管理后台
4. 创建新应用：
   - 应用名称：任意（如 "ReadCore"）
   - 应用类型：选择 "移动应用"
   - 发布部署：可选

### 2. 获取API密钥

在管理后台找到你创建的应用，复制：
- **API Key**（客户端ID）
- **Secret Key**（客户端密钥）

记住这两个密钥，下一步需要用到。

### 3. 在应用中初始化

在你的应用启动代码中（如 `main()` 或 `main_screen.dart`）：

```dart
import 'package:readcore/services/record_service.dart';

// 在应用启动时
final recordService = RecordService();
await recordService.initialize(
  apiKey: 'YOUR_API_KEY_HERE',     // 粘贴你的API Key
  secretKey: 'YOUR_SECRET_KEY_HERE', // 粘贴你的Secret Key
);
```

### 4. 完成！

应用现在可以：
- ✅ 录制语音（最长60秒）
- ✅ 识别语音文字
- ✅ 保存录音和识别结果

## 工作原理

### 流程

```
用户按住按钮
    ↓
开始录音（AudioRecordingService）
    ↓
用户松开按钮
    ↓
停止录音，文件保存
    ↓
发送到百度API进行识别
    ↓
返回识别结果
    ↓
保存到本地SQLite数据库
    ↓
显示在UI上
```

### 关键文件

| 文件                                        | 作用            |
| ------------------------------------------- | --------------- |
| `lib/services/baidu_speech_service.dart`    | 百度API集成核心 |
| `lib/services/record_service.dart`          | 录音和识别协调  |
| `lib/services/audio_recording_service.dart` | 本地录音管理    |
| `lib/services/database_service.dart`        | 数据持久化      |

## 成本和配额

### 免费额度
- **每天500次调用**（足够日常使用）
- **每月50小时语音**

### 付费方案（超出免费额度后）
- ¥0.01 ~ ¥0.03 每小时语音（根据识别准确率）

### 查看使用情况
登录百度AI控制台 → 我的账户 → 使用统计

## 常见问题

### Q1: 如何修改API密钥？

编辑代码中的密钥并重新构建APK：

```dart
await recordService.initialize(
  apiKey: 'NEW_KEY',
  secretKey: 'NEW_SECRET',
);
```

### Q2: 识别失败或返回空结果

**可能原因：**
- API密钥错误 → 检查百度管理后台中的密钥
- 网络不可用 → 检查WiFi或4G连接
- 音频质量差 → 确保麦克风清晰，说话清楚
- 超出配额 → 检查百度控制台的使用统计

**诊断方法：**

在代码中运行诊断：

```dart
final diagnosis = await recordService.diagnoseSpeechToText();
print('诊断结果: $diagnosis');
```

### Q3: 如何支持其他语言？

修改 `lib/services/baidu_speech_service.dart` 中的 `dev_pid` 参数：

```dart
final payload = {
  'dev_pid': 1536,  // 1536=普通话, 1537=搜索, 其他值对应其他语言
  ...
};
```

参考：https://ai.baidu.com/docs#/ASRDoc/top

### Q4: 能否离线识别？

不能。百度语音识别需要网络连接。

**替代方案：**
- 使用设备自带的离线语音识别（Redmi K60支持）
- 等待网络连接后再识别

## API文档参考

- 百度语音识别API：https://ai.baidu.com/docs#/ASRDoc/top
- 快速开始指南：https://cloud.baidu.com/doc/ASR/s/Nlhydzkri

## 下一步

1. ✅ 获取API密钥
2. ✅ 将密钥添加到应用
3. ✅ 测试录音和识别
4. ✅ 部署到生产环境

祝你使用愉快！如有问题，查看应用日志中的 `[BaiduSTT]` 和 `[RecordService]` 信息。
