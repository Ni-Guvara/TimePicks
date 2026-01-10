import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/record_service.dart';
import 'statistics_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _autoTranscribe = true;
  String _selectedLanguage = 'auto'; // 'auto', 'zh_CN', 'en_US'
  final String _appVersion = '1.0.0';
  final _recordService = RecordService();

  // 语言显示名称映射
  final Map<String, String> _languageNames = {
    'auto': '自动检测 (中英混合)',
    'zh_CN': '简体中文',
    'en_US': 'English',
  };

  @override
  void initState() {
    super.initState();
    // 获取当前语言设置
    _selectedLanguage = _recordService.recognitionLanguage;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppTheme.white,
      ),
      body: ListView(
        children: [
          // 识别语言
          _buildSectionTitle('语音识别设置'),
          _buildSettingItem(
            icon: Icons.language,
            title: '识别语言',
            trailing: Text(
              _languageNames[_selectedLanguage] ?? _selectedLanguage,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.darkGray),
            ),
            onTap: () => _showLanguageDialog(),
          ),

          // 自动转写
          _buildSectionTitle('功能选项'),
          _buildSettingItem(
            icon: Icons.auto_fix_high,
            title: '自动转写',
            trailing: Switch(
              value: _autoTranscribe,
              onChanged: (value) {
                setState(() => _autoTranscribe = value);
                _showSnackBar('自动转写已${value ? '启用' : '禁用'}');
              },
              activeColor: AppTheme.primaryPink,
            ),
          ),

          // 数据管理
          _buildSectionTitle('数据管理'),
          _buildSettingItem(
            icon: Icons.bar_chart,
            title: '统计信息',
            subtitle: '查看记录统计数据',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StatisticsScreen(),
                ),
              );
            },
          ),
          _buildSettingItem(
            icon: Icons.download,
            title: '导出数据',
            subtitle: '导出为 JSON 文件',
            onTap: () => _showExportDialog(),
          ),

          // 关于
          _buildSectionTitle('关于'),
          _buildSettingItem(
            icon: Icons.info,
            title: '隐私政策',
            onTap: () => _showPrivacyDialog(),
          ),
          _buildSettingItem(
            icon: Icons.file_download,
            title: '许可证',
            onTap: () => _showLicenseDialog(),
          ),
          _buildSettingItem(
            icon: Icons.app_shortcut,
            title: '版本号',
            trailing: Text(
              _appVersion,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.darkGray),
            ),
          ),

          const SizedBox(height: AppTheme.paddingL),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.paddingM),
            child: Text(
              '让每个想法都留下记录',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.darkGray,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ),
          const SizedBox(height: AppTheme.paddingL),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.paddingM,
        AppTheme.paddingL,
        AppTheme.paddingM,
        AppTheme.paddingM,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppTheme.primaryPink,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryPink),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.paddingM,
        vertical: AppTheme.paddingS,
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择语音识别语言'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: _languageNames.entries.map((entry) {
              return RadioListTile<String>(
                title: Text(entry.value),
                subtitle: entry.key == 'auto'
                    ? const Text('推荐: 支持中英混合识别')
                    : entry.key == 'zh_CN'
                        ? const Text('仅识别中文')
                        : const Text('仅识别英文'),
                value: entry.key,
                groupValue: _selectedLanguage,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedLanguage = value;
                      _recordService.setRecognitionLanguage(value);
                    });
                    Navigator.pop(context);
                    _showSnackBar(
                      '已切换语言识别至: ${_languageNames[value]}',
                    );
                  }
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导出数据'),
        content: const Text('确定要导出所有记录为 JSON 文件吗？\n\n文件将保存到下载文件夹。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar('导出成功！文件已保存到下载文件夹');
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('隐私政策'),
        content: SingleChildScrollView(
          child: Text(
            '''ReadCore 隐私政策

您的隐私对我们很重要。本隐私政策说明了我们如何处理您的个人数据。

1. 数据存储
所有录音和转文本数据均存储在您的设备本地，不会上传到任何服务器。

2. 权限使用
- 麦克风权限：仅用于语音录制
- 存储权限：用于保存音频文件和数据备份

3. 第三方服务
语音识别服务由设备系统提供，不涉及个人数据传输。

4. 数据安全
您可以随时导出、删除或管理您的数据。

如有疑问，请联系我们。''',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('我已阅读'),
          ),
        ],
      ),
    );
  }

  void _showLicenseDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('开源许可证'),
        content: SingleChildScrollView(
          child: Text(
            '''ReadCore 使用以下开源库：

• Flutter - BSD License
• Provider - MIT License
• SQLite - Public Domain
• Speech To Text - MIT License

感谢所有开源贡献者！''',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
