import 'package:flutter_test/flutter_test.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/services/reminder_message_builder.dart';

void main() {
  group('buildReminderMessage', () {
    test('formats zero-scan notification copy', () {
      final p = Product(
        id: '1',
        name: 'biscuits packet',
        tag: 'ME biscuits',
        quantity: 10,
        scanned: 0,
        imagePath: '',
      );
      final msg = buildReminderMessage(p);
      expect(msg, isNotNull);
      expect(msg!.title, 'Hey 🫵🏻👋🏻');
      expect(msg.body, 'You forgot to scan biscuits packet\nDo quick or.....');
    });

    test('formats partial-scan notification copy with tag', () {
      final p = Product(
        id: '2',
        name: 'chocolate',
        tag: 'Matang',
        quantity: 11,
        scanned: 2,
        imagePath: '',
      );
      final msg = buildReminderMessage(p);
      expect(msg, isNotNull);
      expect(msg!.title, 'Hey 🫵🏻👋🏻');
      expect(
        msg.body,
        'Hey 🫵🏻👋🏻 you forgot to scan Matang s chocolate, only 2 scan.\nCome 🫴🏻 scan it.',
      );
    });

    test('returns null when product is fully scanned', () {
      final p = Product(
        id: '3',
        name: 'chocolate',
        tag: 'Matang',
        quantity: 11,
        scanned: 11,
        imagePath: '',
      );
      expect(buildReminderMessage(p), isNull);
    });
  });
}
