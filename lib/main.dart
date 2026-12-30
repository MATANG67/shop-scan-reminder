import 'dart:ui';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/pin_lock_screen.dart';
import 'services/background_reminder_worker.dart';
import 'services/notification_service.dart';
import 'services/pin_security_service.dart';
import 'services/product_repository.dart';
import 'widgets/shutter_lift_overlay.dart';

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
  final _pinService = PinSecurityService();
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    if (widget.enableBackgroundInit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkPinAndInit();
      });
    }
  }

  Future<void> _checkPinAndInit() async {
    try {
      final hasPin = await _pinService.isPinEnabled();
      if (hasPin && mounted) {
        setState(() => _locked = true);
      }
    } catch (_) {}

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
      title: 'Moneyzment',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF007AFF),
        ),
        fontFamily: 'Roboto',
      ),
      home: _locked
          ? PinLockScreen(
              securityService: _pinService,
              onUnlocked: () => setState(() => _locked = false),
            )
          : ShutterLiftOverlay(
              enabled: widget.enableBackgroundInit,
              child: HomeScreen(repository: ProductRepository()),
            ),
    );
  }
}
