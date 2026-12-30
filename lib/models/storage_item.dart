class StorageItem {
  final String id;
  final String name;
  final String tag;
  final int stockQuantity;
  final String imagePath;
  final DateTime updatedAt;

  StorageItem({
    required this.id,
    required this.name,
    required this.tag,
    required int stockQuantity,
    required this.imagePath,
    DateTime? updatedAt,
  })  : stockQuantity = stockQuantity < 0 ? 0 : stockQuantity,
        updatedAt = updatedAt ?? DateTime.now();

  bool get isOutOfStock => stockQuantity <= 0;

  StorageItem copyWith({
    String? id,
    String? name,
    String? tag,
    int? stockQuantity,
    String? imagePath,
    DateTime? updatedAt,
  }) {
    return StorageItem(
      id: id ?? this.id,
      name: name ?? this.name,
      tag: tag ?? this.tag,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      imagePath: imagePath ?? this.imagePath,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tag': tag,
        'stockQuantity': stockQuantity,
        'imagePath': imagePath,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StorageItem.fromJson(Map<String, dynamic> json) {
    return StorageItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unnamed Item',
      tag: json['tag'] as String? ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      imagePath: json['imagePath'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
