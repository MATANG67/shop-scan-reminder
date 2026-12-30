import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/storage_item.dart';

class StorageRepository {
  static const String storageKey = 'shop_scan_storage_v1';

  Future<List<StorageItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StorageItem.fromJson)
          .where((e) => e.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<StorageItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveItem(StorageItem item) async {
    final items = await loadItems();
    final idx = items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.insert(0, item);
    }
    await _saveAll(items);
  }

  Future<void> deleteItem(String id) async {
    final items = await loadItems();
    items.removeWhere((e) => e.id == id);
    await _saveAll(items);
  }

  Future<StorageItem?> findForProduct({
    String? storageItemId,
    required String productName,
  }) async {
    final items = await loadItems();
    if (storageItemId != null && storageItemId.isNotEmpty) {
      for (final item in items) {
        if (item.id == storageItemId) return item;
      }
    }
    final normalized = productName.trim().toLowerCase();
    for (final item in items) {
      if (item.name.trim().toLowerCase() == normalized) return item;
    }
    return null;
  }
}
