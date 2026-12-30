class InvoiceLine {
  final String itemId;
  final String name;
  final int quantity;
  final double unitPrice;
  final double costPrice;
  final double gstRate;

  const InvoiceLine({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.costPrice = 0,
    this.gstRate = 0,
  });

  double get taxableAmount => quantity * unitPrice;
  double get gstAmount => taxableAmount * (gstRate / 100.0);
  double get lineTotal => taxableAmount + gstAmount;
  double get estimatedProfit => (unitPrice - costPrice) * quantity;

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'name': name,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'costPrice': costPrice,
        'gstRate': gstRate,
      };

  factory InvoiceLine.fromJson(Map<String, dynamic> json) {
    return InvoiceLine(
      itemId: json['itemId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0,
      gstRate: (json['gstRate'] as num?)?.toDouble() ?? 0,
    );
  }
}

class Invoice {
  final String id;
  final String invoiceNumber;
  final String customerName;
  final String customerPhone;
  final List<InvoiceLine> lines;
  final bool isInterState;
  final double discount;
  final double cashPaid;
  final double upiPaid;
  final double cardPaid;
  final DateTime createdAt;

  Invoice({
    required this.id,
    required this.invoiceNumber,
    this.customerName = 'Walk-in Customer',
    this.customerPhone = '',
    required this.lines,
    this.isInterState = false,
    this.discount = 0,
    this.cashPaid = 0,
    this.upiPaid = 0,
    this.cardPaid = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get subtotal =>
      lines.fold<double>(0, (sum, l) => sum + l.taxableAmount);
  double get totalGst => lines.fold<double>(0, (sum, l) => sum + l.gstAmount);
  double get cgst => isInterState ? 0 : totalGst / 2;
  double get sgst => isInterState ? 0 : totalGst / 2;
  double get igst => isInterState ? totalGst : 0;
  double get grandTotal => (subtotal + totalGst - discount).clamp(0.0, 99999999);
  double get totalPaid => cashPaid + upiPaid + cardPaid;
  double get totalProfit =>
      lines.fold<double>(0, (sum, l) => sum + l.estimatedProfit) - discount;

  String formatThermalReceipt({int width = 32, String shopName = 'MY SHOP'}) {
    final sep = '-' * width;
    final buf = StringBuffer();
    buf.writeln(shopName.toUpperCase());
    buf.writeln('Bill: $invoiceNumber');
    buf.writeln(
        'Date: ${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}');
    if (customerName.isNotEmpty) buf.writeln('Cust: $customerName');
    buf.writeln(sep);
    for (final l in lines) {
      buf.writeln('${l.name} x${l.quantity}');
      buf.writeln(
          '  ₹${l.unitPrice.toStringAsFixed(2)} + ${l.gstRate.toStringAsFixed(0)}% GST = ₹${l.lineTotal.toStringAsFixed(2)}');
    }
    buf.writeln(sep);
    buf.writeln('Subtotal: ₹${subtotal.toStringAsFixed(2)}');
    if (isInterState) {
      buf.writeln('IGST:     ₹${igst.toStringAsFixed(2)}');
    } else {
      buf.writeln('CGST:     ₹${cgst.toStringAsFixed(2)}');
      buf.writeln('SGST:     ₹${sgst.toStringAsFixed(2)}');
    }
    if (discount > 0) buf.writeln('Discount:-₹${discount.toStringAsFixed(2)}');
    buf.writeln('TOTAL:    ₹${grandTotal.toStringAsFixed(2)}');
    buf.writeln(sep);
    if (cashPaid > 0) buf.writeln('Cash: ₹${cashPaid.toStringAsFixed(2)}');
    if (upiPaid > 0) buf.writeln('UPI:  ₹${upiPaid.toStringAsFixed(2)}');
    if (cardPaid > 0) buf.writeln('Card: ₹${cardPaid.toStringAsFixed(2)}');
    buf.writeln('Thank you for shopping!');
    return buf.toString();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceNumber': invoiceNumber,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'lines': lines.map((l) => l.toJson()).toList(),
        'isInterState': isInterState,
        'discount': discount,
        'cashPaid': cashPaid,
        'upiPaid': upiPaid,
        'cardPaid': cardPaid,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] as String? ?? '',
      invoiceNumber: json['invoiceNumber'] as String? ?? 'INV-001',
      customerName: json['customerName'] as String? ?? 'Walk-in Customer',
      customerPhone: json['customerPhone'] as String? ?? '',
      lines: (json['lines'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(InvoiceLine.fromJson)
          .toList(),
      isInterState: json['isInterState'] as bool? ?? false,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      cashPaid: (json['cashPaid'] as num?)?.toDouble() ?? 0,
      upiPaid: (json['upiPaid'] as num?)?.toDouble() ?? 0,
      cardPaid: (json['cardPaid'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
