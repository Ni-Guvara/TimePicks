# 🔧 Android真机语音识别诊断指南

## 概述

你的应用在真机上语音识别失败。按照本指南逐步诊断，找到根本原因。

---

## 📋 诊断清单

### ☑️ 已修复的问题

**问题**: BaiduSpeechService 中的 `_readAudioFile()` 方法直接返回空字符串

**修复**: 实现了完整的文件读取和 Base64 编码逻辑
- ✅ 检查文件是否存在
- ✅ 验证文件大小
- ✅ 读取文件二进制内容
- ✅ 转换为 Base64 编码并发送

---

## 🚀 真机诊断步骤

### 第1步：安装新APK

1. 连接 Redmi K60 到电脑
2. 使用 `flutter install` 或直接安装APK文件
3. 打开应用

### 第2步：查看完整日志

运行命令查看应用日志：

```bash
adb logcat -s "flutter" | grep -E "\[BaiduSTT\]|\[RecordService\]|\[AudioRecording\]"
```

或者使用 Android Studio 的 Logcat：
- 连接设备
- 点击 View → Tool Windows → Logcat
- 过滤关键字：`[BaiduSTT]` 或 `[RecordService]`

### 第3步：进行测试

在应用中点击录音按钮：

1. **按住按钮** → 开始录音
2. **说几句话** （清晰地说，例如"你好"或"今天天气很好"）
3. **松开按钮** → 停止录音并进行识别
4. **查看日志** → 检查是否有错误

---

## 🔍 日志解读指南

### 预期的正常日志流程

```
[BaiduSTT] ============ 令牌获取开始 ============
[BaiduSTT] 获取访问令牌...
[BaiduSTT] API Key: 已设置
[BaiduSTT] Secret Key: 已设置
[BaiduSTT] HTTP状态码: 200
[BaiduSTT] ✅ 获取访问令牌成功
[BaiduSTT] ============ 令牌获取成功 ============

[AudioRecording] 初始权限状态: true
[AudioRecording] 麦克风权限已授予
[RecordService] 录音已启动: /data/user/0/com.example.readcore/app_flutter/recording_xxx.m4a

[BaiduSTT] ============ API调用开始 ============
[BaiduSTT] 调用百度语音API...
[BaiduSTT] 音频数据长度: 12345 字符
[BaiduSTT] HTTP状态码: 200
[BaiduSTT] 错误代码: 0
[BaiduSTT] ✅ API返回结果: 你好
[BaiduSTT] ============ API调用成功 ============

[RecordService] 识别文本: "你好" (长度: 2)
[RecordService] 记录已保存: xxx
```

### 常见问题的日志特征

#### ❌ 问题1：麦克风权限被拒绝

**日志特征**：
```
[AudioRecording] 初始权限状态: false
[AudioRecording] 请求麦克风权限...
[AudioRecording] 权限请求结果: PermissionStatus.denied
[AudioRecording] 用户拒绝了权限请求
```

**解决方案**：
- 打开 **设置 → 应用 → 语音随记 → 权限 → 麦克风 → 允许**
- 重新启动应用并重试

#### ❌ 问题2：API密钥未设置

**日志特征**：
```
[BaiduSTT] API Key: 未设置
[BaiduSTT] Secret Key: 未设置
[BaiduSTT] ❌ 获取令牌异常
```

**解决方案**：
1. 确认你在代码中调用了初始化方法（在 main.dart 或启动屏幕）：
```dart
await recordService.initialize(
  apiKey: 'YOUR_API_KEY',     // 必须设置
  secretKey: 'YOUR_SECRET_KEY',
);
```

2. 确认密钥来自 https://ai.baidu.com/ 的正确应用
3. 检查密钥是否被复制正确（无多余空格）

#### ❌ 问题3：音频文件为空

**日志特征**：
```
[BaiduSTT] 文件大小: 0 字节
[BaiduSTT] 文件为空
```

**解决方案**：
- 确认你 **说话时说出了足够的音量**
- 检查麦克风是否被物理阻挡
- 尝试用其他app（如系统录音app）测试麦克风

#### ❌ 问题4：网络连接失败

**日志特征**：
```
[BaiduSTT] ❌ API调用异常: SocketException
[BaiduSTT] ❌ API调用异常: TimeoutException
```

**解决方案**：
- 检查设备网络连接（WiFi 或 4G）
- 检查是否能访问 https://aip.baidubce.com/（尝试在浏览器打开）
- 检查防火墙或VPN设置

#### ❌ 问题5：百度API返回错误

**日志特征**：
```
[BaiduSTT] HTTP状态码: 200
[BaiduSTT] 错误代码: 3300
[BaiduSTT] 错误信息: unknown error
```

**百度API常见错误码**：

| 错误码 | 含义         | 解决方案                |
| ------ | ------------ | ----------------------- |
| 3300   | 未知错误     | 检查API密钥和网络       |
| 3301   | 音频格式错误 | 确保是m4a格式           |
| 3302   | 音频质量差   | 重新说话，确保清晰      |
| 3303   | 无音频数据   | 文件为空，检查麦克风    |
| 40001  | 请求参数非法 | 检查dev_pid参数         |
| 40004  | 访问令牌失效 | API密钥或Secret Key错误 |

---

## 🧪 完整诊断工具

如果上述方法还无法找到问题，可以创建一个诊断脚本：

### 在 main.dart 中添加诊断命令

```dart
import 'package:readcore/services/speech_recognition_diagnostics.dart';

void main() {
  runApp(const MyApp());
  
  // 调试：运行诊断
  Future.delayed(const Duration(seconds: 2), () async {
    final diagnostics = SpeechRecognitionDiagnostics();
    await diagnostics.runFullDiagnostics();
    // await diagnostics.testAudioRecording();
    // await diagnostics.testBaiduConnection();
  });
}
```

这会在启动应用2秒后打印完整诊断报告。

---

## 📞 当前配置总结

| 项目           | 当前值               |
| -------------- | -------------------- |
| **识别方式**   | 录音后转写（ASR）    |
| **云服务**     | 百度语音API          |
| **音频格式**   | m4a                  |
| **采样率**     | 16000 Hz             |
| **语言**       | 中文（dev_pid=1537） |
| **网络需求**   | ✅ 必须有网络         |
| **Google依赖** | ❌ 无                 |

---

## ✅ 确认清单

按顺序确认以下项目：

- [ ] APK已重新安装（使用最新版本）
- [ ] 麦克风权限已在设备中授予（设置 → 应用 → 权限 → 麦克风）
- [ ] 百度API密钥已正确设置在应用中
- [ ] 设备有网络连接（WiFi 或 4G）
- [ ] 能访问 https://aip.baidubce.com/（在浏览器测试）
- [ ] 说话时音量足够
- [ ] 已查看并理解了日志输出

完成以上检查后，请提供**完整的日志输出**（从点击录音开始到识别完成或失败），以便进一步诊断。

---

## 🎯 下一步

1. **安装新APK** 并打开日志
2. **进行一次录音** 并记录完整日志
3. **对照日志解读指南** 找出具体问题
4. **根据解决方案** 修复问题

如果仍无法解决，提供：
- 完整的日志输出
- 使用的API密钥状态（是否正确设置）
- 网络连接状态

我将继续帮助诊断。
