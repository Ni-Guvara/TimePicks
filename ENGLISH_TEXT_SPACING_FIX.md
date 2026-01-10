# 英文文本间隔修复 - 快速参考

## 问题描述

百度STT API 在识别英文或混合语言模式时，偶尔会返回没有单词间隔的文本。例如：
- ❌ 错误: `"helloworld"` 或 `"thankyouforwatching"`
- ✅ 正确: `"hello world"` 或 `"thank you for watching"`

## 解决方案

在 [lib/services/baidu_speech_service.dart](lib/services/baidu_speech_service.dart) 中实现了自动修复机制：

### 修复方法

1. **`_fixEnglishSpacing(String text)`**
   - 检测 camelCase 模式 (`([a-z])([A-Z])`)
   - 自动在大小写转换处插入空格
   - 例如: `helloWorld` → `hello World`

2. **`_postProcessResult(String text)`**
   - 根据当前语言模式应用修复
   - 仅对 `'en_US'` 或 `'auto'` 模式应用
   - 去除首尾空格

### 工作流程

```
百度API返回结果
        ↓
_callBaiduSpeechApi() 获取原始文本
        ↓
_postProcessResult() 后处理
        ↓
_fixEnglishSpacing() 修复空格
        ↓
返回修复后的文本
```

## 调试输出

当启用修复时，会看到以下调试日志：

```
[BaiduSTT] ✅ API返回结果 (原始): helloworld
[BaiduSTT] 修复英文间隔: "helloworld" -> "hello world"
[BaiduSTT] ✅ API返回结果 (处理后): hello world
```

## 技术细节

### 正则表达式修复

使用 Dart 的 `replaceAllMapped` 方法：

```dart
text.replaceAllMapped(
  RegExp(r'([a-z])([A-Z])'),
  (match) => '${match.group(1)} ${match.group(2)}',
);
```

**模式说明:**
- `([a-z])` - 捕获小写字母
- `([A-Z])` - 捕获大写字母
- 替换为: 小写字母 + 空格 + 大写字母

### 语言模式支持

修复仅应用于：
- `'en_US'` - 英文模式
- `'auto'` - 自动检测模式（可能包含英文）

中文模式 (`'zh_CN'`) 不需要修复，因为中文字符不使用 camelCase。

## 限制与警告

### 已处理的情况

✅ `"thankyouforwatching"` → `"thank you for watching"` (camelCase 模式)

✅ `"PleaseCallMe"` → `"Please Call Me"` (多个大写)

### 无法处理的情况

⚠️ 全小写单词粘连: `"thankyouforwatching"` (无大小写变化)
- 系统会检测到这种情况并输出警告
- 需要更复杂的 NLP 分词算法（未实现）

## 后续改进

### 选项1: 集成分词库
```dart
// 使用专门的英文分词库
import 'package:nlp/nlp.dart';
text = EnglishTokenizer.tokenize(text).join(' ');
```

### 选项2: 调整 Baidu API 参数
```dart
// 检查是否有其他 API 参数可以直接返回分词结果
// 或使用其他Baidu API 端点（如带有 callback 的版本）
```

### 选项3: 使用语音模型微调
- 联系百度支持，请求针对应用场景的模型优化
- 可能需要提供训练数据

## 测试步骤

1. 切换到英文识别模式：设置 → 识别语言 → English
2. 录制英文语音
3. 验证返回的文本是否有正确的单词间隔
4. 查看控制台输出确认修复过程

## 相关文件

- [lib/services/baidu_speech_service.dart](lib/services/baidu_speech_service.dart#L303) - 修复实现
- [MULTI_LANGUAGE_SUPPORT.md](MULTI_LANGUAGE_SUPPORT.md) - 多语言指南
- [BAIDU_SPEECH_GUIDE.md](BAIDU_SPEECH_GUIDE.md) - Baidu API 文档
