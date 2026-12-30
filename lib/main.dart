import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/background_reminder_worker.dart';
import 'services/notification_service.dart';
import 'services/product_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  await NotificationService.instance.requestPermission();
  await BackgroundReminderWorker.init();
  runApp(const ShopScanApp());
}

class ShopScanApp extends StatelessWidget {
  const ShopScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shop Scan Reminder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF007AFF),
        ),
        fontFamily: 'Roboto',
      ),
      home: HomeScreen(repository: ProductRepository()),
    );
  }
}
