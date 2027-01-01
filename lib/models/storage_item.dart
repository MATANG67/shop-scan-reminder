class StorageItem {
  final String id;
  final String name;
  final String tag;
  final String skuCode;
  final int stockQuantity;
  final int lowStockThreshold;
  final double costPrice;
  final double sellingPrice;
  final double gstRate;
  final String batchNo;
  final DateTime? expiryDate;
  final String imagePath;
  final DateTime updatedAt;

  StorageItem({
    required this.id,
    required this.name,
    required this.tag,
    this.skuCode = '',
    required int stockQuantity,
    this.lowStockThreshold = 5,
    this.costPrice = 0,
    this.sellingPrice = 0,
    this.gstRate = 0,
    this.batchNo = '',
    this.expiryDate,
    required this.imagePath,
    DateTime? updatedAt,
  })  : stockQuantity = stockQuantity < 0 ? 0 : stockQuantity,
        updatedAt = updatedAt ?? DateTime.now();

  bool get isOutOfStock => stockQuantity <= 0;
  bool get isLowStock => stockQuantity > 0 && stockQuantity <= lowStockThreshold;

  double get gstAmountPerUnit => sellingPrice * (gstRate / 100.0);
  double get sellingPriceWithGst => sellingPrice + gstAmountPerUnit;
  double get profitPerUnit => sellingPrice - costPrice;
  double get marginPercent =>
      sellingPrice > 0 ? (profitPerUnit / sellingPrice) * 100.0 : 0.0;
  double get totalStockValue => sellingPrice * stockQuantity;
  double get totalStockCost => costPrice * stockQuantity;
  double get potentialStockProfit => profitPerUnit * stockQuantity;

  bool isExpired([DateTime? now]) {
    if (expiryDate == null) return false;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final exp = DateTime(expiryDate!.year, expiryDate!.month, expiryDate!.day);
    return exp.isBefore(todayDate);
  }

  bool isExpiringSoon([DateTime? now]) {
    if (expiryDate == null || isExpired(now)) return false;
    final today = now ?? DateTime.now();
    final diff = expiryDate!.difference(today).inDays;
    return diff >= 0 && diff <= 30;
  }

  String get formattedExpiry {
    if (expiryDate == null) return '';
    final d = expiryDate!.day.toString().padLeft(2, '0');
    final m = expiryDate!.month.toString().padLeft(2, '0');
    final y = expiryDate!.year.toString();
    return '$d/$m/$y';
  }

  StorageItem copyWith({
    String? id,
    String? name,
    String? tag,
    String? skuCode,
    int? stockQuantity,
    int? lowStockThreshold,
    double? costPrice,
    double? sellingPrice,
    double? gstRate,
    String? batchNo,
    DateTime? expiryDate,
    String? imagePath,
    DateTime? updatedAt,
  }) {
    return StorageItem(
      id: id ?? this.id,
      name: name ?? this.name,
      tag: tag ?? this.tag,
      skuCode: skuCode ?? this.skuCode,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      gstRate: gstRate ?? this.gstRate,
      batchNo: batchNo ?? this.batchNo,
      expiryDate: expiryDate ?? this.expiryDate,
      imagePath: imagePath ?? this.imagePath,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tag': tag,
        'skuCode': skuCode,
        'stockQuantity': stockQuantity,
        'lowStockThreshold': lowStockThreshold,
        'costPrice': costPrice,
        'sellingPrice': sellingPrice,
        'gstRate': gstRate,
        'batchNo': batchNo,
        'expiryDate': expiryDate?.toIso8601String(),
        'imagePath': imagePath,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StorageItem.fromJson(Map<String, dynamic> json) {
    return StorageItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unnamed Item',
      tag: json['tag'] as String? ?? '',
      skuCode: json['skuCode'] as String? ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (json['lowStockThreshold'] as num?)?.toInt() ?? 5,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0,
      gstRate: (json['gstRate'] as num?)?.toDouble() ?? 0,
      batchNo: json['batchNo'] as String? ?? '',
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      imagePath: json['imagePath'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
