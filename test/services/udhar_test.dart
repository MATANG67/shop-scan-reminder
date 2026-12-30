import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/udhar_entry.dart';
import 'package:shop_scan_reminder/services/udhar_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('UdharEntry calculates remaining, overdue, and formats DD/MM/YYYY', () {
    final entry = UdharEntry(
      id: 'u1',
      customerName: 'Donat trunk',
      debtAmount: 10,
      paidAmount: 0,
      recoveryDate: DateTime(2027, 1, 1),
      contactNumber: '123456789',
    );
    expect(entry.remainingAmount, 10);
    expect(entry.isSettled, isFalse);
    expect(entry.formattedRecoveryDate, '01/01/2027');
    expect(entry.isOverdue(DateTime(2026, 12, 30)), isFalse);
    expect(entry.isOverdue(DateTime(2027, 1, 1)), isTrue);
  });

  test('UdharRepository saves, records partial payment, settles, and deletes',
      () async {
    final repo = UdharRepository();
    await repo.saveEntry(UdharEntry(
      id: 'u1',
      customerName: 'Donat trunk',
      debtAmount: 10,
      paidAmount: 0,
      recoveryDate: DateTime(2027, 1, 1),
      contactNumber: '123456789',
    ));

    final partial = await repo.recordPayment('u1', 4);
    expect(partial?.paidAmount, 4);
    expect(partial?.remainingAmount, 6);
    expect(partial?.isSettled, isFalse);

    final settled = await repo.recordPayment('u1', 10);
    expect(settled?.paidAmount, 10);
    expect(settled?.remainingAmount, 0);
    expect(settled?.isSettled, isTrue);

    await repo.deleteEntry('u1');
    expect(await repo.loadEntries(), isEmpty);
  });
}
