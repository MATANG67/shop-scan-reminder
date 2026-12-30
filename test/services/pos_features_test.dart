import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/invoice.dart';
import 'package:shop_scan_reminder/models/storage_item.dart';
import 'package:shop_scan_reminder/services/invoice_repository.dart';
import 'package:shop_scan_reminder/services/shop_ops_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Invoice calculates CGST+SGST, IGST, split payment, and thermal receipt',
      () {
    final inv = Invoice(
      id: 'i1',
      invoiceNumber: 'INV-0001',
      customerName: 'Ramesh',
      lines: const [
        InvoiceLine(
          itemId: '1',
          name: 'Chocolate',
          quantity: 2,
          unitPrice: 100,
          costPrice: 70,
          gstRate: 18,
        ),
      ],
      cashPaid: 100,
      upiPaid: 136,
    );

    expect(inv.subtotal, 200);
    expect(inv.cgst, 18);
    expect(inv.sgst, 18);
    expect(inv.igst, 0);
    expect(inv.grandTotal, 236);
    expect(inv.totalProfit, 60);
    expect(inv.formatThermalReceipt(width: 32), contains('INV-0001'));

    final csv = InvoiceRepository.buildGstrCsv([inv]);
    expect(csv, contains('INV-0001'));
    expect(csv, contains('18.00'));
  });

  test('StorageItem detects low stock, expired, and expiring soon', () {
    final now = DateTime(2026, 12, 30);
    final low = StorageItem(
      id: 's1',
      name: 'Biscuits',
      tag: 'ME',
      stockQuantity: 3,
      lowStockThreshold: 5,
      expiryDate: DateTime(2027, 1, 10),
      imagePath: '',
    );
    expect(low.isLowStock, isTrue);
    expect(low.isExpired(now), isFalse);
    expect(low.isExpiringSoon(now), isTrue);
  });

  test('ShopOpsRepository awards loyalty points per ₹20 spent', () async {
    final ops = ShopOpsRepository();
    await ops.addLoyaltyPoints(name: 'Ramesh', phone: '9876543210', spent: 250);
    final list = await ops.loadLoyalty();
    expect(list.length, 1);
    expect(list.first.points, 12);
  });
}
