import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/services/product_repository.dart';

void main() {
  group('ProductRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saves, increments capped at quantity, resets, and deletes', () async {
      final repo = ProductRepository();
      final p = Product(
        id: 'p1',
        name: 'chocolate',
        tag: 'Matang',
        quantity: 2,
        scanned: 0,
        imagePath: '/tmp/choc.png',
      );
      await repo.saveProduct(p);
      expect((await repo.loadProducts()).length, 1);

      final inc1 = await repo.incrementScan('p1');
      expect(inc1?.scanned, 1);

      final inc2 = await repo.incrementScan('p1');
      expect(inc2?.scanned, 2);

      final inc3 = await repo.incrementScan('p1');
      expect(inc3?.scanned, 2);

      final reset = await repo.resetScan('p1');
      expect(reset?.scanned, 0);

      await repo.deleteProduct('p1');
      expect(await repo.loadProducts(), isEmpty);
    });

    test('handles corrupted JSON gracefully', () async {
      SharedPreferences.setMockInitialValues({
        ProductRepository.storageKey: '{not valid json',
      });
      final repo = ProductRepository();
      expect(await repo.loadProducts(), isEmpty);
    });
  });
}
