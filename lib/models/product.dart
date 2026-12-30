class Product {
  final String id;
  final String name;
  final String tag;
  final int quantity;
  final int scanned;
  final String imagePath;
  final String? storageItemId;
  final DateTime createdAt;

  Product({
    required this.id,
    required this.name,
    required this.tag,
    required int quantity,
    int scanned = 0,
    required this.imagePath,
    this.storageItemId,
    DateTime? createdAt,
  })  : quantity = quantity < 1 ? 1 : quantity,
        scanned = scanned < 0
            ? 0
            : (scanned > (quantity < 1 ? 1 : quantity)
                ? (quantity < 1 ? 1 : quantity)
                : scanned),
        createdAt = createdAt ?? DateTime.now();

  bool get isComplete => scanned >= quantity;
  bool get isZeroScan => scanned == 0;
  bool get isPartialScan => scanned > 0 && scanned < quantity;
  double get progress =>
      quantity > 0 ? (scanned / quantity).clamp(0.0, 1.0) : 0.0;
  int get remaining => (quantity - scanned).clamp(0, quantity);

  Product copyWith({
    String? id,
    String? name,
    String? tag,
    int? quantity,
    int? scanned,
    String? imagePath,
    String? storageItemId,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      tag: tag ?? this.tag,
      quantity: quantity ?? this.quantity,
      scanned: scanned ?? this.scanned,
      imagePath: imagePath ?? this.imagePath,
      storageItemId: storageItemId ?? this.storageItemId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tag': tag,
        'quantity': quantity,
        'scanned': scanned,
        'imagePath': imagePath,
        'storageItemId': storageItemId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawQty = (json['quantity'] as num?)?.toInt() ?? 1;
    final rawScanned = (json['scanned'] as num?)?.toInt() ?? 0;
    return Product(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unnamed Product',
      tag: json['tag'] as String? ?? '',
      quantity: rawQty,
      scanned: rawScanned,
      imagePath: json['imagePath'] as String? ?? '',
      storageItemId: json['storageItemId'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
