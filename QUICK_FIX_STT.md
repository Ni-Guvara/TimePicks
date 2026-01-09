# 🚨 Android 虚拟机语音识别失败 - 快速解决方案

## ⚡ 3 分钟快速诊断

### 步骤 1: 检查虚拟机类型
```bash
# 查看虚拟机列表
adb devices -l

# 或打开 Android Studio → Device Manager
# 查看虚拟设备名称是否包含 "Google Play"
```

**关键指标**:
- ✅ 包含 "Google Play" → 支持语音识别
- ❌ 纯 AOSP 或 Android Open Source Project → 不支持

### 步骤 2: 查看实时日志
```bash
# 清空日志
flutter logs --clear

# 运行应用
flutter run

# 在另一个终端观看日志（重点看这些关键字）
flutter logs | grep -E "STT|RecordService|Microphone"
```

### 步骤 3: 测试流程
1. 点击麦克风按钮
2. **清晰地说一句话**（例如："你好"）
3. 松开按钮
4. 观察日志中是否有识别结果

---

## 🔧 问题排查树

```
语音识别失败？
│
├─ 看错误提示是否提到权限？
│  ├─ YES → 手动授予麦克风权限
│  │        设置 > 应用 > ReadCore > 权限 > 麦克风 > 允许
│  └─ NO → 继续
│
├─ 虚拟机名称中有 "Google Play" 吗？
│  ├─ NO → ⚠️ 这是主要问题！
│  │       需要创建新虚拟机（见下方）
│  └─ YES → 继续
│
├─ 日志中看到 "[STT] 初始化完成: true" 吗？
│  ├─ NO → STT 服务初始化失败
│  │       可能是 Google Play 问题
│  └─ YES → 继续
│
├─ 日志中看到 "[STT] 最终结果:" 吗？
│  ├─ NO → 虚拟机可能无网络
│  │       检查虚拟机网络设置（见下方）
│  └─ YES → ✅ 识别成功！
│            如果仍显示错误，可能是其他问题
```

---

## ✅ 最可能的解决方案（按优先级）

### 解决方案 1️⃣: 重建虚拟机（包含 Google Play）
**99% 的情况下这能解决问题**

#### Android Studio 方式：
1. 打开 Android Studio
2. 点击 **Tools** → **Device Manager**
3. 点击 **Create device**
4. 选择 **Pixel 4a** 或更新的设备
5. 系统镜像选择 **Google Play** (不是 AOSP)
6. API 级别选择 **31+**
7. 完成创建并启动

#### 命令行方式：
```bash
# 列出可用的系统镜像（包含 Google Play）
sdkmanager --list | grep "google_play"

# 下载带 Google Play 的镜像
sdkmanager "system-images;android-31;google_apis_playstore;x86_64"

# 创建虚拟设备
avdmanager create avd -n Pixel_4a_API31_GooglePlay \
  -k "system-images;android-31;google_apis_playstore;x86_64" \
  -d "Pixel 4a"

# 启动虚拟设备
emulator -avd Pixel_4a_API31_GooglePlay
```

---

### 解决方案 2️⃣: 修复现有虚拟机网络
如果已经有虚拟机，网络配置可能有问题

#### 在 Android Studio 中：
1. Device Manager → 选择虚拟设备
2. 点击编辑图标 (✏️)
3. 展开 "Show Advanced Settings"
4. 找到 "Network" 部分
5. 确保 "Simulated network speed" 不是 "none"
6. 确保 "Simulated network latency" 不是 "none"
7. 点击 "Finish"

#### 重启虚拟机：
```bash
# 关闭虚拟机
adb emu kill

# 重新启动
emulator -avd <your_avd_name>
```

---

### 解决方案 3️⃣: 在真机上测试
如果有 Android 真机，这是最快的

```bash
# 启用 USB 调试
# 设置 > 开发者选项 > USB 调试 > 启用

# 连接真机
adb devices

# 运行应用
flutter run
```

---

## 📝 常见错误及解决

### ❌ 错误: "语音识别失败或无音频输入"

**检查项**:
1. ✅ 虚拟机是否包含 Google Play？
   ```bash
   # 查看虚拟设备详情
   cat ~/.android/avd/<your_avd>/hardware-qemu.ini | grep system_dir
   # 如果路径包含 "google_apis_playstore" 则正确
   ```

2. ✅ 说话是否足够清晰？
   - 不要说得太轻
   - 避免背景噪音
   - 虚拟机的麦克风模拟可能不完美

3. ✅ 网络是否正常？
   ```bash
   # 在虚拟机中测试网络
   adb shell ping 8.8.8.8
   # 应该看到成功的 ping 结果
   ```

4. ✅ 权限是否已授予？
   ```bash
   # 查看权限状态
   adb shell pm dump com.example.readcore | grep RECORD_AUDIO
   # 应该看到 "android.permission.RECORD_AUDIO: granted"
   
   # 如果未授予，手动授予
   adb shell pm grant com.example.readcore android.permission.RECORD_AUDIO
   ```

---

### ❌ 错误: "E/SpeechRecognition: error 1"

**原因**: 网络错误或无法连接到 Google 服务

**解决**:
```bash
# 确保虚拟机有网络
adb shell settings get global http_proxy
# 应该返回空值

# 重启虚拟机网络
adb shell /system/bin/netcfg eth0 down
adb shell /system/bin/netcfg eth0 up
```

---

### ❌ 错误: "isAvailable is false"

**原因**: STT 服务不可用（通常是没有 Google Play）

**解决**:
- 必须使用包含 Google Play 的虚拟机
- 重建虚拟机（见解决方案 1️⃣）

---

## 🧪 测试虚拟机 STT 支持

创建一个简单的 Dart 测试程序：

```dart
// 在 main.dart 中添加
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 测试 STT
  final stt = SpeechToTextService();
  await stt.initialize();
  
  print('STT 可用: ${stt.isListening}');
  
  runApp(MyApp());
}
```

---

## 📊 推荐的虚拟机配置

| 属性     | 推荐值                  |
| -------- | ----------------------- |
| 设备     | Pixel 4a 或更新         |
| 系统镜像 | Google Play (不是 AOSP) |
| API 级别 | 31+ (Android 12+)       |
| RAM      | 4GB+                    |
| 存储     | 50GB+                   |
| ABI      | x86_64                  |
| 麦克风   | 启用 (Default)          |
| 网络     | NAT (正常速度)          |

---

## 🚀 验证修复

修复后运行以下命令验证：

```bash
# 1. 清理并重新构建
flutter clean
flutter pub get

# 2. 启动应用
flutter run

# 3. 在日志中查找成功的识别消息
flutter logs | grep "最终结果"

# 4. 期望的日志输出示例：
# [STT] 最终结果: 你好这是测试文字
# [RecordService] 识别文本: "你好这是测试文字"
# [RecordService] 记录已保存: xxxxxxxx-xxxx-xxxx
```

---

## 💡 额外提示

### 禁用虚拟机 GPU 加速（如果出现其他问题）
```bash
emulator -avd <your_avd> -no-gpu
```

### 增加虚拟机性能
```bash
# 在虚拟机配置中启用硬件加速
# Android Studio → Device Manager → Edit → CPU/ABI
# 选择带 "(with Google APIs)" 的版本
```

### 查看虚拟机完整日志
```bash
# 虚拟机的完整日志
adb logcat | grep -i "speech\|microphone\|record"
```

---

## ✨ 总结

**如果使用正确配置的虚拟机（包含 Google Play），语音识别应该能正常工作！**

大部分问题都是因为使用了纯 AOSP 虚拟机而没有 Google Play 服务。

**立即检查**: 虚拟机名称中是否包含 "Google Play"？

---

**需要帮助？**
- 查看 `SPEECH_RECOGNITION_DIAGNOSIS.md` 获取详细诊断步骤
- 查看应用日志中的 `[STT]` 和 `[RecordService]` 标记的消息
- 尝试在真机上测试来排除虚拟机相关问题
