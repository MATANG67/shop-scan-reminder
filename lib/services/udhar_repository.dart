import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/udhar_entry.dart';

class UdharRepository {
  static const String storageKey = 'shop_scan_udhar_v1';

  Future<List<UdharEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map(UdharEntry.fromJson)
          .where((e) => e.id.isNotEmpty)
          .toList();
      list.sort((a, b) {
        if (a.isSettled != b.isSettled) return a.isSettled ? 1 : -1;
        return a.recoveryDate.compareTo(b.recoveryDate);
      });
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<UdharEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveEntry(UdharEntry entry) async {
    final entries = await loadEntries();
    final idx = entries.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      entries[idx] = entry;
    } else {
      entries.insert(0, entry);
    }
    await _saveAll(entries);
  }

  Future<void> deleteEntry(String id) async {
    final entries = await loadEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveAll(entries);
  }

  Future<UdharEntry?> recordPayment(String id, double amount) async {
    if (amount <= 0) return null;
    final entries = await loadEntries();
    final idx = entries.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    final current = entries[idx];
    final updated = current.copyWith(
      paidAmount: (current.paidAmount + amount).clamp(0.0, current.debtAmount),
    );
    entries[idx] = updated;
    await _saveAll(entries);
    return updated;
  }
}
