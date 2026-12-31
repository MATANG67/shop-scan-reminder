import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/services/sfx_service.dart';
import 'package:shop_scan_reminder/services/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SfxService.instance.setEnabled(true);
    await ThemeController.instance.setMode(ThemeMode.light, playSound: false);
  });

  test('SfxService persists toggle and tracks played sound effects', () async {
    SfxService.instance.playShutterOpen();
    expect(SfxService.instance.lastPlayed, AppSfx.shutterOpen);

    SfxService.instance.playCashRegister();
    expect(SfxService.instance.lastPlayed, AppSfx.cashRegister);

    await SfxService.instance.setEnabled(false);
    expect(SfxService.instance.isEnabled, isFalse);

    SfxService.instance.lastPlayed = null;
    SfxService.instance.playTap();
    expect(SfxService.instance.lastPlayed, isNull);
  });

  test('ThemeController loads, switches modes, and persists dark mode',
      () async {
    expect(ThemeController.instance.mode, ThemeMode.light);

    await ThemeController.instance.setMode(ThemeMode.dark);
    expect(ThemeController.instance.mode, ThemeMode.dark);
    expect(ThemeController.instance.isDark, isTrue);
    expect(SfxService.instance.lastPlayed, AppSfx.togglePop);

    await ThemeController.instance.load();
    expect(ThemeController.instance.mode, ThemeMode.dark);
  });
}
