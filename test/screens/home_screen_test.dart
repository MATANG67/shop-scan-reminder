import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/screens/home_screen.dart';
import 'package:shop_scan_reminder/services/product_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders empty state and Add Product button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          repository: ProductRepository(),
          initialProducts: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('Add Product'), findsOneWidget);
  });

  testWidgets('renders products and filters by tag pill', (tester) async {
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
      MaterialApp(
        home: HomeScreen(
          repository: ProductRepository(),
          initialProducts: items,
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
  });
}
