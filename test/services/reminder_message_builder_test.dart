import 'package:flutter_test/flutter_test.dart';
import 'package:shop_scan_reminder/models/product.dart';
import 'package:shop_scan_reminder/services/message_templates.dart';
import 'package:shop_scan_reminder/services/reminder_message_builder.dart';

void main() {
  group('buildReminderMessage', () {
    test('formats polished zero-scan notification copy and rotates templates',
        () {
      final p = Product(
        id: '1',
        name: 'biscuits packet',
        tag: 'ME biscuits',
        quantity: 10,
        scanned: 0,
        imagePath: '',
      );
      final msg0 = buildReminderMessage(p, seed: 0);
      final msg1 = buildReminderMessage(p, seed: 1);
      expect(msg0, isNotNull);
      expect(msg1, isNotNull);
      expect(msg0!.body, contains('biscuits packet'));
      expect(msg0.body, isNot(equals(msg1!.body)));
    });

    test('formats polished partial-scan notification copy with tag', () {
      final p = Product(
        id: '2',
        name: 'chocolate',
        tag: 'Matang',
        quantity: 11,
        scanned: 2,
        imagePath: '',
      );
      final msg0 = buildReminderMessage(p, seed: 0);
      final msg1 = buildReminderMessage(p, seed: 1);
      expect(msg0, isNotNull);
      expect(msg0!.body, contains('Matang'));
      expect(msg0.body, contains('chocolate'));
      expect(msg0.body, isNot(equals(msg1!.body)));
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

  group('MessageTemplates', () {
    test('auto-rotates polished Udhar and Offer templates', () {
      final u0 = MessageTemplates.buildUdharReminderMessage(
        customerName: 'Rohan',
        shopName: 'Matang Store',
        amount: '250',
        recoveryDate: '05/01/2027',
        seed: 0,
      );
      final u1 = MessageTemplates.buildUdharReminderMessage(
        customerName: 'Rohan',
        shopName: 'Matang Store',
        amount: '250',
        recoveryDate: '05/01/2027',
        seed: 1,
      );
      expect(u0, contains('Rohan'));
      expect(u0, contains('₹250'));
      expect(u0, isNot(equals(u1)));

      final o0 = MessageTemplates.buildOfferBroadcastMessage(
        shopName: 'Matang Store',
        seed: 0,
      );
      final o1 = MessageTemplates.buildOfferBroadcastMessage(
        shopName: 'Matang Store',
        seed: 1,
      );
      expect(o0, contains('Matang Store'));
      expect(o0, isNot(equals(o1)));
      expect(MessageTemplates.nanoBananaPresets.length, greaterThanOrEqualTo(4));
    });
  });
}
