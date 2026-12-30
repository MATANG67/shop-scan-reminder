import 'package:flutter_test/flutter_test.dart';
import 'package:shop_scan_reminder/models/product.dart';

void main() {
  group('Product', () {
    test('clamps quantity >= 1 and 0 <= scanned <= quantity', () {
      final p = Product.fromJson({
        'id': '1',
        'name': 'biscuits packet',
        'tag': 'ME biscuits',
        'quantity': 0,
        'scanned': 5,
        'imagePath': '',
      });
      expect(p.quantity, 1);
      expect(p.scanned, 1);
      expect(p.isComplete, isTrue);
    });

    test('identifies zero-scan and partial-scan states', () {
      final zero = Product(
        id: '1',
        name: 'biscuits packet',
        tag: 'ME biscuits',
        quantity: 10,
        scanned: 0,
        imagePath: '',
      );
      expect(zero.isZeroScan, isTrue);
      expect(zero.isPartialScan, isFalse);
      expect(zero.isComplete, isFalse);

      final partial = zero.copyWith(scanned: 2, quantity: 11);
      expect(partial.isZeroScan, isFalse);
      expect(partial.isPartialScan, isTrue);
      expect(partial.remaining, 9);
    });
  });
}
