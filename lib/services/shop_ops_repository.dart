import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shop_ops.dart';

class ShopOpsRepository {
  static const String _suppliersKey = 'shop_scan_suppliers_v1';
  static const String _staffKey = 'shop_scan_staff_v1';
  static const String _loyaltyKey = 'shop_scan_loyalty_v1';
  static const String _expensesKey = 'shop_scan_expenses_v1';
  static const String _scanSalesKey = 'shop_scan_sales_v1';

  Future<List<SupplierOrder>> loadSuppliers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_suppliersKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(SupplierOrder.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSupplier(SupplierOrder order) async {
    final list = await loadSuppliers();
    final idx = list.indexWhere((e) => e.id == order.id);
    if (idx >= 0) {
      list[idx] = order;
    } else {
      list.insert(0, order);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _suppliersKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<List<StaffMember>> loadStaff() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_staffKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(StaffMember.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveStaff(StaffMember staff) async {
    final list = await loadStaff();
    final idx = list.indexWhere((e) => e.id == staff.id);
    if (idx >= 0) {
      list[idx] = staff;
    } else {
      list.insert(0, staff);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _staffKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<List<LoyaltyCustomer>> loadLoyalty() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_loyaltyKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(LoyaltyCustomer.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addLoyaltyPoints({
    required String name,
    required String phone,
    required double spent,
  }) async {
    if (phone.trim().isEmpty) return;
    final list = await loadLoyalty();
    final earned = (spent / 20).floor(); // 1 point per ₹20 spent
    final idx = list.indexWhere((e) => e.phone.trim() == phone.trim());
    if (idx >= 0) {
      final c = list[idx];
      list[idx] = c.copyWith(
        name: name.isNotEmpty ? name : c.name,
        points: c.points + earned,
        totalSpent: c.totalSpent + spent,
      );
    } else {
      list.insert(
        0,
        LoyaltyCustomer(
          id: phone.trim(),
          name: name.isEmpty ? 'Customer' : name,
          phone: phone.trim(),
          points: earned,
          totalSpent: spent,
        ),
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _loyaltyKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<List<ShopExpense>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_expensesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(ShopExpense.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveExpense(ShopExpense expense) async {
    final list = await loadExpenses();
    list.insert(0, expense);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _expensesKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  Future<List<ScanSaleRecord>> loadScanSales() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scanSalesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map<String, dynamic>>()
          .map(ScanSaleRecord.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> recordScanSale(ScanSaleRecord sale) async {
    final list = await loadScanSales();
    list.insert(0, sale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _scanSalesKey, jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}
