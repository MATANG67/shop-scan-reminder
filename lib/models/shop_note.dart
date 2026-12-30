class ShopNote {
  final String id;
  final String title;
  final String content;
  final bool pinned;
  final DateTime updatedAt;

  ShopNote({
    required this.id,
    required this.title,
    required this.content,
    this.pinned = false,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  ShopNote copyWith({
    String? id,
    String? title,
    String? content,
    bool? pinned,
    DateTime? updatedAt,
  }) {
    return ShopNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      pinned: pinned ?? this.pinned,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'pinned': pinned,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ShopNote.fromJson(Map<String, dynamic> json) {
    return ShopNote(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      pinned: json['pinned'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
