import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'notification_service.dart';
import 'product_repository.dart';

const String _periodicTaskName = 'shop_scan_periodic_reminder';
const String _periodicTaskUniqueId = 'shop_scan_periodic_reminder_unique';
const String _oneOffTaskName = 'shop_scan_short_reminder';
const String _oneOffTaskUniqueId = 'shop_scan_short_reminder_unique';
const String _enabledKey = 'shop_scan_reminders_enabled';
const String _intervalKey = 'shop_scan_reminders_interval_min';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final repo = ProductRepository();
      final products = await repo.loadProducts();
      await NotificationService.instance.showPendingReminders(products);

      if (task == _oneOffTaskName) {
        final enabled = await BackgroundReminderWorker.isEnabled();
        final minutes = await BackgroundReminderWorker.getIntervalMinutes();
        if (enabled && minutes < 15) {
          await Workmanager().registerOneOffTask(
            _oneOffTaskUniqueId,
            _oneOffTaskName,
            initialDelay: Duration(minutes: minutes),
            existingWorkPolicy: ExistingWorkPolicy.replace,
          );
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  });
}

class BackgroundReminderWorker {
  static const List<int> supportedIntervalsMinutes = [5, 10, 15, 30, 60, 120];
  static Timer? _foregroundTimer;

  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher);
    final enabled = await isEnabled();
    if (enabled) {
      final minutes = await getIntervalMinutes();
      await schedulePeriodic(Duration(minutes: minutes));
    }
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? true;
  }

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
    if (enabled) {
      final minutes = await getIntervalMinutes();
      await schedulePeriodic(Duration(minutes: minutes));
    } else {
      await cancel();
    }
  }

  static Future<int> getIntervalMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getInt(_intervalKey) ?? 10;
    return supportedIntervalsMinutes.contains(val) ? val : 10;
  }

  static Future<void> setIntervalMinutes(int minutes) async {
    final valid = supportedIntervalsMinutes.contains(minutes) ? minutes : 10;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_intervalKey, valid);
    if (await isEnabled()) {
      await schedulePeriodic(Duration(minutes: valid));
    }
  }

  static Future<void> schedulePeriodic(Duration interval) async {
    final minutes = interval.inMinutes.clamp(5, 120);
    _foregroundTimer?.cancel();
    _foregroundTimer = Timer.periodic(Duration(minutes: minutes), (_) async {
      await sendRemindersNow();
    });

    if (minutes < 15) {
      await Workmanager().cancelByUniqueName(_periodicTaskUniqueId);
      await Workmanager().registerOneOffTask(
        _oneOffTaskUniqueId,
        _oneOffTaskName,
        initialDelay: Duration(minutes: minutes),
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
    } else {
      await Workmanager().cancelByUniqueName(_oneOffTaskUniqueId);
      await Workmanager().registerPeriodicTask(
        _periodicTaskUniqueId,
        _periodicTaskName,
        frequency: Duration(minutes: minutes),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    }
  }

  static Future<void> cancel() async {
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
    await Workmanager().cancelByUniqueName(_periodicTaskUniqueId);
    await Workmanager().cancelByUniqueName(_oneOffTaskUniqueId);
  }

  static Future<int> sendRemindersNow() async {
    final repo = ProductRepository();
    final products = await repo.loadProducts();
    return NotificationService.instance.showPendingReminders(products);
  }
}
