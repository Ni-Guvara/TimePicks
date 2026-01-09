# Android 虚拟机语音识别问题诊断指南

## 🔴 问题现象
- 点击麦克风图标开始录音
- 说话并松开按钮
- 显示"语音识别失败或无音频输入"

---

## 🔍 可能的原因及解决方案

### 1️⃣ **Android 虚拟机缺少 Google Play Services**
**症状**: `speech_to_text` 在虚拟机上返回空字符串

**解决方案**:
```bash
# 选择包含 Google Play Services 的虚拟机镜像
# 在 Android Studio 中创建新虚拟设备时：
# ✅ 选择 "Google Play" 镜像 （不是 "Android Open Source Project"）
# ✅ API 级别：28+ 推荐
# ✅ 为虚拟机分配足够的 RAM (≥2GB)
```

**检查虚拟机是否包含 Google Play**:
- 打开 Android Studio → Device Manager
- 查看虚拟设备列表
- 设备名称中包含 "Google Play" 则支持
- 如果只是纯 AOSP 镜像，则不支持语音识别

---

### 2️⃣ **语音识别引擎未安装**
**症状**: 语音识别服务返回错误

**解决方案**:
```bash
# 在虚拟机中手动安装语音识别数据
adb shell pm enable com.google.android.googlequicksearchbox
adb shell pm enable com.google.android.apps.genie.geniewidget

# 确保 Google 服务框架已启用
adb shell pm enable com.google.android.gms
```

---

### 3️⃣ **麦克风权限问题**
**症状**: 请求权限时被拒绝，或权限未正确授予

**检查权限状态**:
```bash
# 查看应用权限
adb shell pm dump com.example.readcore | grep -i permission

# 主动授予麦克风权限
adb shell pm grant com.example.readcore android.permission.RECORD_AUDIO

# 验证权限是否已授予
adb shell pm dump com.example.readcore | grep "android.permission.RECORD_AUDIO"
```

**在虚拟机中手动授予**:
1. 打开设置 (Settings)
2. 应用 (Apps) → ReadCore
3. 权限 (Permissions)
4. 麦克风 (Microphone) → 允许 (Allow)

---

### 4️⃣ **虚拟机音频设置**
**症状**: 虚拟机没有配置麦克风

**检查虚拟机配置**:
```bash
# 查看虚拟机的硬件配置文件
cat ~/.android/avd/Pixel_API_31/hardware-qemu.ini | grep -i audio

# 或在 Android Studio 中：
# Device Manager → 编辑设备 (Edit) → 检查 "Audio input" 是否启用
```

**启用虚拟机麦克风**:
1. Android Studio → Device Manager
2. 找到虚拟设备，点击 "Edit"
3. 找到 "Audio input"，确保选择了 "Default"
4. 保存并重启虚拟机

---

### 5️⃣ **超时设置过短**
**症状**: 识别过程中因超时而返回空值

**当前设置**:
```dart
Future<String> startListening({
  Duration timeout = const Duration(seconds: 61)
}) async {
```

**对于虚拟机可增加超时时间**:
```dart
// 在 speech_to_text_service.dart 中修改
Future<String> startListening({
  Duration timeout = const Duration(seconds: 90)  // ← 改为 90 秒
}) async {
```

---

## ✅ 完整的故障排查流程

### 第一步：查看实时日志
```bash
# 清空之前的日志
flutter logs --clear

# 启动应用并查看实时日志
flutter run

# 在另一个终端观察日志
flutter logs | grep -i "STT\|RecordService"

# 期望看到类似的日志：
# [STT] 初始化语音识别服务...
# [STT] 初始化完成: true
# [STT] 开始监听语音...
# [STT] 识别结果: 你的语音文字 (最终: true)
# [RecordService] 识别文本: "你的语音文字"
```

### 第二步：检查权限日志
```bash
flutter run
# 在应用启动时，应该看到权限请求对话框
# 用户点击 "Allow" 后，应该看到：
# [Microphone permission granted]
```

### 第三步：测试语音识别
```bash
# 1. 点击麦克风按钮
# 2. 清晰地说一句话 (如："你好，这是测试")
# 3. 松开按钮

# 查看日志中是否有:
# [STT] 最终结果: 你好这是测试
```

### 第四步：检查录音文件
```bash
# 查看是否生成了录音文件
adb shell ls -la /data/data/com.example.readcore/app_flutter/

# 期望看到:
# recording_xxxxx-xxxxx-xxxxx.m4a

# 提取并验证文件
adb pull /data/data/com.example.readcore/app_flutter/recording_*.m4a ./
file recording_*.m4a  # 应显示 "MPEG-4 Audio"
```

---

## 🛠️ 临时解决方案

### 方案 A: 使用真机测试（推荐）
**真机通常支持完整的 Google Play Services**

```bash
# 连接 Android 真机 (USB 调试已启用)
adb devices

# 运行应用
flutter run
```

---

### 方案 B: 使用特定版本的虚拟机
**创建包含 Google Play 的虚拟机**

```bash
# 推荐配置：
# - Device: Pixel 4 或更新
# - Android: API 31 (Android 12) 或更新
# - ABI: x86_64
# - Preset: Google Play
# - RAM: 4GB+
```

---

### 方案 C: 降级 speech_to_text 版本
**在 pubspec.yaml 中**:

```yaml
dependencies:
  speech_to_text: ^6.1.0  # 改为更稳定的版本
```

然后运行:
```bash
flutter clean
flutter pub get
flutter run
```

---

## 📊 常见错误信息解析

| 错误信息                         | 原因             | 解决方案                       |
| -------------------------------- | ---------------- | ------------------------------ |
| `speech_to_text not initialized` | STT 服务未初始化 | 确保 `initialize()` 被正确调用 |
| `isAvailable is false`           | 设备不支持 STT   | 使用包含 Google Play 的虚拟机  |
| `onError: Error 1`               | 网络错误         | 虚拟机可能无网络访问           |
| `onError: Error 5`               | 无法识别         | 噪音太大或语言不匹配           |
| `Timeout`                        | 识别超时         | 增加超时时间或网络太慢         |
| 空字符串返回                     | 识别失败         | 检查日志中的具体错误           |

---

## 🔧 调试关键点

### 启用详细日志
在 `main.dart` 中：
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 启用详细日志
  debugPrintBeginFrameBanner = true;
  debugPrintEndFrameBanner = true;
  
  // ... 其他初始化代码 ...
}
```

### 添加进度指示
修改 `recording_screen.dart`：
```dart
// 在 UI 中显示当前状态
Text(
  '状态: ${_statusMessage.isEmpty ? "等待..." : _statusMessage}',
  style: const TextStyle(color: Colors.grey),
),
```

### 监听网络状态
```bash
# 确保虚拟机能访问网络
adb shell ping 8.8.8.8

# 如果无网络，在虚拟机设置中启用网络：
# Device Manager → 编辑 → Network → 选择 "NAT"
```

---

## 📝 最终诊断清单

在报告问题前，请检查：

- [ ] 虚拟机包含 "Google Play" 镜像
- [ ] 虚拟机 API 级别 ≥ 28
- [ ] 虚拟机已分配足够 RAM (≥2GB)
- [ ] 虚拟机音频输入已启用
- [ ] 应用麦克风权限已授予
- [ ] 清晰地说话（不是低声细语）
- [ ] 查看 `flutter logs` 中的详细错误
- [ ] 尝试在真机上测试

---

## 🆘 如果仍然失败

### 收集诊断信息
```bash
# 1. 获取完整日志
flutter logs > full_logs.txt

# 2. 获取虚拟机信息
adb shell getprop | grep ro.build > device_info.txt

# 3. 获取权限信息
adb shell pm dump com.example.readcore > permissions.txt

# 4. 检查是否有录音文件
adb shell ls -la /data/data/com.example.readcore/app_flutter/ > files.txt
```

### 尝试的最小化测试
```dart
// 在 main.dart 中添加测试代码
void main() async {
  // ... 现有代码 ...
  
  // 测试 STT 可用性
  final stt = SpeechToTextService();
  final initialized = await stt.initialize();
  debugPrint('[TEST] STT initialized: $initialized');
}
```

---

**提示**: 大多数情况下，使用包含 Google Play 的虚拟机即可解决问题！🎉
