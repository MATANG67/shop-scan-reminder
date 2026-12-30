import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/main.dart';

void main() {
  testWidgets('ShopScanApp renders HomeScreen immediately without blocking',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ShopScanApp(enableBackgroundInit: false));
    await tester.pump();
    expect(find.text('Moneyzment'), findsOneWidget);
  });
}
