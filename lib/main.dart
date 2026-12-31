import 'dart:ui';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/pin_lock_screen.dart';
import 'services/background_reminder_worker.dart';
import 'services/notification_service.dart';
import 'services/pin_security_service.dart';
import 'services/product_repository.dart';
import 'services/sfx_service.dart';
import 'services/theme_controller.dart';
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

class _BouncyScrollBehavior extends MaterialScrollBehavior {
  const _BouncyScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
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
    await ThemeController.instance.load();
    await SfxService.instance.init();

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

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF007AFF),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Roboto',
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? const Color(0xFF131B2E).withValues(alpha: 0.96)
            : Colors.white.withValues(alpha: 0.96),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Moneyzment',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _BouncyScrollBehavior(),
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: ThemeController.instance.mode,
          themeAnimationDuration: const Duration(milliseconds: 360),
          themeAnimationCurve: Curves.easeOutCubic,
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
      },
    );
  }
}
