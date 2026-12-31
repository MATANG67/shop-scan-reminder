import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sfx_service.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static const String _prefKey = 'moneyzment_theme_mode';

  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;

  bool get isDark => _mode == ThemeMode.dark;

  bool isEffectiveDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      _mode = switch (saved) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode next, {bool playSound = true}) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    if (playSound) {
      SfxService.instance.playToggle();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = switch (next) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await prefs.setString(_prefKey, val);
    } catch (_) {}
  }

  Future<void> toggleDark(BuildContext context) async {
    final currentlyDark = isEffectiveDark(context);
    await setMode(currentlyDark ? ThemeMode.light : ThemeMode.dark);
  }
}
