import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/screens/home_screen.dart';
import 'package:shop_scan_reminder/services/product_repository.dart';
import 'package:shop_scan_reminder/services/sfx_service.dart';
import 'package:shop_scan_reminder/services/theme_controller.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SfxService.instance.setEnabled(true);
    await ThemeController.instance.setMode(ThemeMode.light, playSound: false);
  });

  testWidgets('renders empty state, Add Product button, and fits 360dp width',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          repository: ProductRepository(),
          initialProducts: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Moneyzment'), findsOneWidget);
    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('Add Product'), findsOneWidget);
  });

  testWidgets('renders products, filters by tag pill, and toggles Dark Mode',
      (tester) async {
    final items = [
      Product(
        id: '1',
        name: 'biscuits packet',
        tag: 'ME biscuits',
        quantity: 10,
        scanned: 0,
        imagePath: '',
      ),
      Product(
        id: '2',
        name: 'chocolate',
        tag: 'Matang',
        quantity: 11,
        scanned: 2,
        imagePath: '',
      ),
    ];

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: ThemeController.instance,
        builder: (context, _) => MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          themeMode: ThemeController.instance.mode,
          home: HomeScreen(
            repository: ProductRepository(),
            initialProducts: items,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('biscuits packet'), findsOneWidget);
    expect(find.text('chocolate'), findsOneWidget);
    expect(find.text('0/10'), findsOneWidget);
    expect(find.text('2/11'), findsOneWidget);

    await tester.tap(find.text('Matang').first);
    await tester.pumpAndSettle();

    expect(find.text('chocolate'), findsOneWidget);
    expect(find.text('biscuits packet'), findsNothing);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();
    expect(ThemeController.instance.mode, ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
  });
}
