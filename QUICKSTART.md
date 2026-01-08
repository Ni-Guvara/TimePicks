# 快速开始指南

## 🎯 项目概览

ReadCore 是一个现代化的**语音转文字随记 App**，采用 Figma 设计稿实现，包含完整的 UI 交互系统。

---

## 🚀 快速启动

### 1. 安装依赖（如需要）
```bash
flutter pub get
```

### 2. 运行应用
```bash
flutter run
```

### 3. 构建应用
```bash
# Android
flutter build apk

# iOS
flutter build ios

# Web
flutter build web
```

---

## 📱 功能导览

### 首页（录音页）
- 点击中央大麦克风按钮开始录音
- 再次点击停止并自动保存
- 查看最近 3 条记录
- 点击右上角齿轮进入设置

### 历史页
- 搜索功能：快速查找记录
- 自动分组：按今天/昨天/更早分组
- 收藏标记：星标重要记录
- 点击卡片查看详情

### 详情页
- 🎵 播放音频记录
- ✏️ 编辑标题和内容
- ⭐ 收藏/取消收藏
- 🗑️ 删除记录
- 📊 查看记录统计信息

### 设置页
- 选择识别语言
- 启用/禁用自动转写
- 导出数据为 JSON
- 查看隐私政策和许可证

---

## 🎨 UI 亮点

### 渐变设计
- 首页背景：粉红 → 橙色 → 黄色渐变
- 增强视觉吸引力

### 组件库
| 组件         | 文件                             | 说明             |
| ------------ | -------------------------------- | ---------------- |
| RecordButton | `lib/widgets/record_button.dart` | 脉冲动画录音按钮 |
| RecordCard   | `lib/widgets/record_card.dart`   | 记录展示卡片     |

### 主题系统
- 统一的配色
- 一致的间距规范
- 可复用的样式

---

## 📂 核心文件说明

| 文件                               | 用途         |
| ---------------------------------- | ------------ |
| `lib/main.dart`                    | 应用入口     |
| `lib/theme/app_theme.dart`         | 全局主题配置 |
| `lib/screens/capture_screen.dart`  | 首页 + 导航  |
| `lib/screens/history_screen.dart`  | 历史列表     |
| `lib/screens/settings_screen.dart` | 设置页       |
| `lib/screens/detail_screen.dart`   | 详情页       |

---

## 🔧 常见修改

### 改变主题颜色
编辑 `lib/theme/app_theme.dart`：
```dart
static const Color primaryPink = Color(0xFFYourColor);
```

### 改变渐变色
```dart
static const LinearGradient homeGradient = LinearGradient(
  colors: [Color1, Color2, Color3, Color4],
);
```

### 改变导航项
编辑 `lib/screens/capture_screen.dart` 的 `BottomNavigationBar`

---

## 🐛 故障排除

### 构建错误
```bash
# 清理缓存
flutter clean
flutter pub get
flutter pub upgrade

# 重新构建
flutter run
```

### 导入错误
- 确保 `lib/utils/format_utils.dart` 存在
- 检查导入别名 `as format_utils`

### 界面显示异常
- 检查 Material 3 主题是否启用
- 清除 build 文件夹重新构建

---

## 📚 扩展阅读

- [Flutter 官方文档](https://flutter.dev/docs)
- [Material Design 3](https://m3.material.io/)
- [Dart 官方文档](https://dart.dev/guides)

---

## 📞 支持

如有问题或建议，请参考 `DEVELOPMENT.md` 或 `ARCHITECTURE.md`

---

**祝你使用愉快！** 🎉
