class SupplierOrder {
  final String id;
  final String supplierName;
  final String itemName;
  final int quantity;
  final double totalCost;
  final double paidAmount;
  final DateTime createdAt;

  SupplierOrder({
    required this.id,
    required this.supplierName,
    required this.itemName,
    required this.quantity,
    required this.totalCost,
    this.paidAmount = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get dueAmount => (totalCost - paidAmount).clamp(0.0, totalCost);

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplierName': supplierName,
        'itemName': itemName,
        'quantity': quantity,
        'totalCost': totalCost,
        'paidAmount': paidAmount,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SupplierOrder.fromJson(Map<String, dynamic> json) => SupplierOrder(
        id: json['id'] as String? ?? '',
        supplierName: json['supplierName'] as String? ?? '',
        itemName: json['itemName'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0,
        paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class StaffMember {
  final String id;
  final String name;
  final String role;
  final String shift;
  final double monthlySalary;
  final double advancePaid;
  final int daysPresent;

  const StaffMember({
    required this.id,
    required this.name,
    this.role = 'Staff',
    this.shift = '9 AM - 9 PM',
    this.monthlySalary = 0,
    this.advancePaid = 0,
    this.daysPresent = 0,
  });

  double get balanceSalary =>
      (monthlySalary - advancePaid).clamp(0.0, monthlySalary);

  StaffMember copyWith({
    String? id,
    String? name,
    String? role,
    String? shift,
    double? monthlySalary,
    double? advancePaid,
    int? daysPresent,
  }) =>
      StaffMember(
        id: id ?? this.id,
        name: name ?? this.name,
        role: role ?? this.role,
        shift: shift ?? this.shift,
        monthlySalary: monthlySalary ?? this.monthlySalary,
        advancePaid: advancePaid ?? this.advancePaid,
        daysPresent: daysPresent ?? this.daysPresent,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'shift': shift,
        'monthlySalary': monthlySalary,
        'advancePaid': advancePaid,
        'daysPresent': daysPresent,
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        role: json['role'] as String? ?? 'Staff',
        shift: json['shift'] as String? ?? '9 AM - 9 PM',
        monthlySalary: (json['monthlySalary'] as num?)?.toDouble() ?? 0,
        advancePaid: (json['advancePaid'] as num?)?.toDouble() ?? 0,
        daysPresent: (json['daysPresent'] as num?)?.toInt() ?? 0,
      );
}

class LoyaltyCustomer {
  final String id;
  final String name;
  final String phone;
  final int points;
  final double totalSpent;

  const LoyaltyCustomer({
    required this.id,
    required this.name,
    required this.phone,
    this.points = 0,
    this.totalSpent = 0,
  });

  LoyaltyCustomer copyWith({
    String? id,
    String? name,
    String? phone,
    int? points,
    double? totalSpent,
  }) =>
      LoyaltyCustomer(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        points: points ?? this.points,
        totalSpent: totalSpent ?? this.totalSpent,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'points': points,
        'totalSpent': totalSpent,
      };

  factory LoyaltyCustomer.fromJson(Map<String, dynamic> json) =>
      LoyaltyCustomer(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        points: (json['points'] as num?)?.toInt() ?? 0,
        totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0,
      );
}

class ShopExpense {
  final String id;
  final String title;
  final double amount;
  final DateTime createdAt;

  ShopExpense({
    required this.id,
    required this.title,
    required this.amount,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ShopExpense.fromJson(Map<String, dynamic> json) => ShopExpense(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ScanSaleRecord {
  final String id;
  final String productId;
  final String storageItemId;
  final String productName;
  final int quantity;
  final double costPrice;
  final double sellingPrice;
  final double gstRate;
  final DateTime createdAt;

  ScanSaleRecord({
    required this.id,
    required this.productId,
    required this.storageItemId,
    required this.productName,
    this.quantity = 1,
    required this.costPrice,
    required this.sellingPrice,
    this.gstRate = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get revenue => sellingPrice * quantity;
  double get gstAmount => revenue * (gstRate / 100.0);
  double get grandTotal => revenue + gstAmount;
  double get totalCost => costPrice * quantity;
  double get profit => (sellingPrice - costPrice) * quantity;

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'storageItemId': storageItemId,
        'productName': productName,
        'quantity': quantity,
        'costPrice': costPrice,
        'sellingPrice': sellingPrice,
        'gstRate': gstRate,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ScanSaleRecord.fromJson(Map<String, dynamic> json) => ScanSaleRecord(
        id: json['id'] as String? ?? '',
        productId: json['productId'] as String? ?? '',
        storageItemId: json['storageItemId'] as String? ?? '',
        productName: json['productName'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0,
        sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0,
        gstRate: (json['gstRate'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
