import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/record_service.dart';
import 'screens/capture_screen.dart';
import 'theme/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final recordService = RecordService();

  // 初始化百度语音服务（默认为自动检测中英混合）
  await recordService.initialize(
    apiKey: 'FL4yBBOfRzEc9iGjlyRtFvVe',
    secretKey: 'ScvfWZBWx8oOlRWmlGQvNMhiG0xpFjcC',
    language: 'auto', // 支持: 'zh_CN' (汉语), 'en_US' (英语), 'auto' (自动检测)
  );

  // 请求麦克风权限
  await Permission.microphone.request();
  runApp(MyApp(recordService: recordService));
}

class MyApp extends StatelessWidget {
  final RecordService recordService;

  const MyApp({
    super.key,
    required this.recordService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<RecordService>.value(value: recordService),
      ],
      child: MaterialApp(
        title: 'ReadCore - 语音转文字随记',
        theme: AppTheme.lightTheme,
        home: const CaptureScreen(),
      ),
    );
  }
}
