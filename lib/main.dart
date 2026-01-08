import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/record_service.dart';
import 'screens/home_screen.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final recordService = RecordService();
  await recordService.initialize();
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
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
