import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';

class ProductRepository {
  static const String storageKey = 'shop_scan_products_v1';

  Future<List<Product>> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .where((p) => p.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(products.map((p) => p.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }

  Future<void> saveProduct(Product product) async {
    final products = await loadProducts();
    final index = products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      products[index] = product;
    } else {
      products.insert(0, product);
    }
    await _saveAll(products);
  }

  Future<void> deleteProduct(String id) async {
    final products = await loadProducts();
    products.removeWhere((p) => p.id == id);
    await _saveAll(products);
  }

  Future<Product?> incrementScan(String id) async {
    final products = await loadProducts();
    final index = products.indexWhere((p) => p.id == id);
    if (index < 0) return null;
    final current = products[index];
    final nextScanned =
        current.scanned < current.quantity ? current.scanned + 1 : current.quantity;
    final updated = current.copyWith(scanned: nextScanned);
    products[index] = updated;
    await _saveAll(products);
    return updated;
  }

  Future<Product?> resetScan(String id) async {
    final products = await loadProducts();
    final index = products.indexWhere((p) => p.id == id);
    if (index < 0) return null;
    final updated = products[index].copyWith(scanned: 0);
    products[index] = updated;
    await _saveAll(products);
    return updated;
  }
}
