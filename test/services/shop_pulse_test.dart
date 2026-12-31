import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/services/shop_pulse_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ShopPulseService tracks daily scans, warehouse scans, and streaks',
      () async {
    final day1 = DateTime(2026, 12, 30, 10);
    final s1 = await ShopPulseService.instance.load(now: day1);
    expect(s1.streakDays, 1);
    expect(s1.totalToday, 0);

    await ShopPulseService.instance.recordScan(isWarehouse: false, now: day1);
    await ShopPulseService.instance.recordScan(isWarehouse: true, now: day1);
    expect(ShopPulseService.instance.snapshot.todayScans, 1);
    expect(ShopPulseService.instance.snapshot.todayWarehouseScans, 1);
    expect(ShopPulseService.instance.snapshot.totalToday, 2);

    final day2 = DateTime(2026, 12, 31, 9);
    final s2 = await ShopPulseService.instance.load(now: day2);
    expect(s2.streakDays, 2);
    expect(s2.totalToday, 0);
  });
}
