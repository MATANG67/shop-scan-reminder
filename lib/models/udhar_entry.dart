class UdharEntry {
  final String id;
  final String customerName;
  final double debtAmount;
  final double paidAmount;
  final DateTime recoveryDate;
  final String contactNumber;
  final DateTime createdAt;

  UdharEntry({
    required this.id,
    required this.customerName,
    required double debtAmount,
    double paidAmount = 0,
    required this.recoveryDate,
    required this.contactNumber,
    DateTime? createdAt,
  })  : debtAmount = debtAmount < 0 ? 0 : debtAmount,
        paidAmount = paidAmount < 0
            ? 0
            : (paidAmount > (debtAmount < 0 ? 0 : debtAmount)
                ? (debtAmount < 0 ? 0 : debtAmount)
                : paidAmount),
        createdAt = createdAt ?? DateTime.now();

  double get remainingAmount =>
      (debtAmount - paidAmount).clamp(0.0, debtAmount);

  bool get isSettled => remainingAmount <= 0.001;

  bool isOverdue([DateTime? now]) {
    if (isSettled) return false;
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final recDate =
        DateTime(recoveryDate.year, recoveryDate.month, recoveryDate.day);
    return !todayDate.isBefore(recDate);
  }

  String get formattedRecoveryDate {
    final d = recoveryDate.day.toString().padLeft(2, '0');
    final m = recoveryDate.month.toString().padLeft(2, '0');
    final y = recoveryDate.year.toString();
    return '$d/$m/$y';
  }

  UdharEntry copyWith({
    String? id,
    String? customerName,
    double? debtAmount,
    double? paidAmount,
    DateTime? recoveryDate,
    String? contactNumber,
    DateTime? createdAt,
  }) {
    return UdharEntry(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      debtAmount: debtAmount ?? this.debtAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      recoveryDate: recoveryDate ?? this.recoveryDate,
      contactNumber: contactNumber ?? this.contactNumber,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerName': customerName,
        'debtAmount': debtAmount,
        'paidAmount': paidAmount,
        'recoveryDate': recoveryDate.toIso8601String(),
        'contactNumber': contactNumber,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UdharEntry.fromJson(Map<String, dynamic> json) {
    return UdharEntry(
      id: json['id'] as String? ?? '',
      customerName: json['customerName'] as String? ?? 'Unknown',
      debtAmount: (json['debtAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      recoveryDate: DateTime.tryParse(json['recoveryDate'] as String? ?? '') ??
          DateTime.now(),
      contactNumber: json['contactNumber'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
