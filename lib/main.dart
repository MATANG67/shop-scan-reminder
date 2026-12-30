import 'dart:ui';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/background_reminder_worker.dart';
import 'services/notification_service.dart';
import 'services/product_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled async error: $error');
    return true;
  };
  runApp(const ShopScanApp());
}

class ShopScanApp extends StatefulWidget {
  final bool enableBackgroundInit;

  const ShopScanApp({
    super.key,
    this.enableBackgroundInit = true,
  });

  @override
  State<ShopScanApp> createState() => _ShopScanAppState();
}

class _ShopScanAppState extends State<ShopScanApp> {
  @override
  void initState() {
    super.initState();
    if (widget.enableBackgroundInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initServicesSafely();
      });
    }
  }

  Future<void> _initServicesSafely() async {
    try {
      await NotificationService.instance.init();
      await NotificationService.instance.requestPermission();
    } catch (e) {
      debugPrint('Notification init skipped: $e');
    }
    try {
      await BackgroundReminderWorker.init();
    } catch (e) {
      debugPrint('Background worker init skipped: $e');
    }
  }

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
