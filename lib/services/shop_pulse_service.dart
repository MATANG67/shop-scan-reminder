import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ShopPulseSnapshot {
  final int streakDays;
  final int todayScans;
  final int todayWarehouseScans;
  final int dailyGoal;
  final double todayProfit;

  const ShopPulseSnapshot({
    this.streakDays = 1,
    this.todayScans = 0,
    this.todayWarehouseScans = 0,
    this.dailyGoal = 10,
    this.todayProfit = 0.0,
  });

  int get totalToday => todayScans + todayWarehouseScans;
  double get goalProgress =>
      dailyGoal > 0 ? (totalToday / dailyGoal).clamp(0.0, 1.0) : 0.0;
}

class ShopPulseService extends ChangeNotifier {
  ShopPulseService._();
  static final ShopPulseService instance = ShopPulseService._();

  static const _kLastDate = 'shop_pulse_last_date';
  static const _kStreak = 'shop_pulse_streak';
  static const _kTodayScans = 'shop_pulse_today_scans';
  static const _kTodayWarehouse = 'shop_pulse_today_warehouse';
  static const _kGoal = 'shop_pulse_goal';
  static const _kTodayProfit = 'shop_pulse_today_profit';

  ShopPulseSnapshot _snapshot = const ShopPulseSnapshot();
  ShopPulseSnapshot get snapshot => _snapshot;

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<ShopPulseSnapshot> load({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final current = now ?? DateTime.now();
    final todayKey = _dateKey(current);
    final yesterdayKey = _dateKey(current.subtract(const Duration(days: 1)));

    final lastDate = prefs.getString(_kLastDate) ?? '';
    int streak = prefs.getInt(_kStreak) ?? 0;
    int scans = prefs.getInt(_kTodayScans) ?? 0;
    int warehouse = prefs.getInt(_kTodayWarehouse) ?? 0;
    double todayProfit = prefs.getDouble(_kTodayProfit) ?? 0.0;
    final goal = prefs.getInt(_kGoal) ?? 10;

    if (lastDate != todayKey) {
      if (lastDate == yesterdayKey) {
        streak = streak < 1 ? 1 : streak + 1;
      } else {
        streak = 1;
      }
      scans = 0;
      warehouse = 0;
      todayProfit = 0.0;
      await prefs.setString(_kLastDate, todayKey);
      await prefs.setInt(_kStreak, streak);
      await prefs.setInt(_kTodayScans, 0);
      await prefs.setInt(_kTodayWarehouse, 0);
      await prefs.setDouble(_kTodayProfit, 0.0);
    }

    _snapshot = ShopPulseSnapshot(
      streakDays: streak < 1 ? 1 : streak,
      todayScans: scans,
      todayWarehouseScans: warehouse,
      dailyGoal: goal,
      todayProfit: todayProfit,
    );
    notifyListeners();
    return _snapshot;
  }

  Future<void> recordScan({
    bool isWarehouse = false,
    double profitDelta = 0.0,
    DateTime? now,
  }) async {
    await load(now: now);
    final prefs = await SharedPreferences.getInstance();
    final nextScans = _snapshot.todayScans + (isWarehouse ? 0 : 1);
    final nextWarehouse =
        _snapshot.todayWarehouseScans + (isWarehouse ? 1 : 0);
    final nextProfit = _snapshot.todayProfit + profitDelta;
    await prefs.setInt(_kTodayScans, nextScans);
    await prefs.setInt(_kTodayWarehouse, nextWarehouse);
    await prefs.setDouble(_kTodayProfit, nextProfit);
    _snapshot = ShopPulseSnapshot(
      streakDays: _snapshot.streakDays,
      todayScans: nextScans,
      todayWarehouseScans: nextWarehouse,
      dailyGoal: _snapshot.dailyGoal,
      todayProfit: nextProfit,
    );
    notifyListeners();
  }
}
