import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/invoice.dart';

class InvoiceRepository {
  static const String storageKey = 'shop_scan_invoices_v1';
  static const String paymentQrPathKey = 'shop_scan_payment_qr_path_v1';
  static const String shopNameKey = 'shop_scan_shop_name_v1';

  Future<List<Invoice>> loadInvoices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Invoice.fromJson)
          .where((i) => i.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveInvoice(Invoice invoice) async {
    final list = await loadInvoices();
    list.insert(0, invoice);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(list.map((i) => i.toJson()).toList()),
    );
  }

  Future<String> getPaymentQrImagePath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(paymentQrPathKey) ?? '';
  }

  Future<void> setPaymentQrImagePath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(paymentQrPathKey, path.trim());
  }

  Future<String> getShopName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(shopNameKey) ?? 'My Shop';
  }

  Future<void> setShopName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(shopNameKey, name.trim());
  }

  static String buildGstrCsv(List<Invoice> invoices) {
    final buf = StringBuffer();
    buf.writeln(
        'InvoiceNo,Date,Customer,TaxableValue,CGST,SGST,IGST,TotalGST,GrandTotal');
    for (final inv in invoices) {
      final date =
          '${inv.createdAt.day.toString().padLeft(2, '0')}/${inv.createdAt.month.toString().padLeft(2, '0')}/${inv.createdAt.year}';
      buf.writeln(
          '${inv.invoiceNumber},$date,"${inv.customerName}",${inv.subtotal.toStringAsFixed(2)},${inv.cgst.toStringAsFixed(2)},${inv.sgst.toStringAsFixed(2)},${inv.igst.toStringAsFixed(2)},${inv.totalGst.toStringAsFixed(2)},${inv.grandTotal.toStringAsFixed(2)}');
    }
    return buf.toString();
  }
}
