import 'package:flutter_test/flutter_test.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/services/notification_service.dart';

void main() {
  group('NotificationService.buildPendingEntries', () {
    test('skips complete products and formats zero + partial entries', () {
      final products = [
        Product(
          id: 'p1',
          name: 'biscuits packet',
          tag: 'ME biscuits',
          quantity: 10,
          scanned: 0,
          imagePath: '',
        ),
        Product(
          id: 'p2',
          name: 'chocolate',
          tag: 'Matang',
          quantity: 11,
          scanned: 2,
          imagePath: '',
        ),
        Product(
          id: 'p3',
          name: 'juice',
          tag: 'Fresh',
          quantity: 5,
          scanned: 5,
          imagePath: '',
        ),
      ];

      final entries = NotificationService.buildPendingEntries(products);
      expect(entries.length, 2);
      expect(entries[0].productId, 'p1');
      expect(
        entries[0].body,
        'You forgot to scan biscuits packet\nDo quick or.....',
      );
      expect(entries[1].productId, 'p2');
      expect(
        entries[1].body,
        'Hey 🫵🏻👋🏻 you forgot to scan Matang s chocolate, only 2 scan.\nCome 🫴🏻 scan it.',
      );
    });
  });
}
