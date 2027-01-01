import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/shop_ops.dart';
import 'package:shop_scan_reminder/models/storage_item.dart';
import 'package:shop_scan_reminder/services/shop_ops_repository.dart';
import 'package:shop_scan_reminder/services/shop_pulse_service.dart';
import 'package:shop_scan_reminder/services/storage_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StorageItem pricing, GST & Profit', () {
    test('calculates GST, selling price w/ GST, profit per unit, and margin', () {
      final item = StorageItem(
        id: 'st-1',
        name: 'Chocolate',
        tag: 'Snacks',
        stockQuantity: 11,
        costPrice: 40,
        sellingPrice: 55,
        gstRate: 10,
        imagePath: '',
      );

      expect(item.gstAmountPerUnit, closeTo(5.5, 0.001));
      expect(item.sellingPriceWithGst, closeTo(60.5, 0.001));
      expect(item.profitPerUnit, closeTo(15.0, 0.001));
      expect(item.marginPercent, closeTo(27.27, 0.05));
      expect(item.totalStockValue, closeTo(605.0, 0.001));
      expect(item.potentialStockProfit, closeTo(165.0, 0.001));
    });
  });

  group('ScanSaleRecord & Storage decrement P&L', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('scanning 6 of 11 in storage leaves 5 and records P&L', () async {
      final storageRepo = StorageRepository();
      final opsRepo = ShopOpsRepository();

      final initial = StorageItem(
        id: 'choco-1',
        name: 'Chocolate',
        tag: 'Matang',
        stockQuantity: 11,
        costPrice: 40,
        sellingPrice: 55,
        gstRate: 5,
        imagePath: '',
      );
      await storageRepo.saveItem(initial);

      // Simulate 6 verified scans
      for (var i = 0; i < 6; i++) {
        final current = await storageRepo.findForProduct(
          storageItemId: 'choco-1',
          productName: 'Chocolate',
        );
        expect(current, isNotNull);
        expect(current!.stockQuantity, greaterThan(0));
        final next = current.copyWith(stockQuantity: current.stockQuantity - 1);
        await storageRepo.saveItem(next);
        await opsRepo.recordScanSale(
          ScanSaleRecord(
            id: 'sale-$i',
            productId: 'prod-1',
            storageItemId: current.id,
            productName: current.name,
            quantity: 1,
            costPrice: current.costPrice,
            sellingPrice: current.sellingPrice,
            gstRate: current.gstRate,
          ),
        );
        await ShopPulseService.instance.recordScan(
          isWarehouse: false,
          profitDelta: current.profitPerUnit,
        );
      }

      final after = await storageRepo.findForProduct(
        storageItemId: 'choco-1',
        productName: 'Chocolate',
      );
      expect(after!.stockQuantity, 5);

      final sales = await opsRepo.loadScanSales();
      expect(sales.length, 6);
      final totalProfit = sales.fold<double>(0, (s, e) => s + e.profit);
      final totalRevenue = sales.fold<double>(0, (s, e) => s + e.grandTotal);
      final totalGst = sales.fold<double>(0, (s, e) => s + e.gstAmount);
      expect(totalProfit, closeTo(90.0, 0.001)); // 6 * (55 - 40)
      expect(totalGst, closeTo(16.5, 0.001)); // 6 * (55 * 0.05)
      expect(totalRevenue, closeTo(346.5, 0.001)); // 6 * 57.75
    });
  });
}
