class VoiceNote {
  final String id;
  final String title;
  final String filePath;
  final int durationSeconds;
  final DateTime createdAt;

  VoiceNote({
    required this.id,
    required this.title,
    required this.filePath,
    required this.durationSeconds,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'durationSeconds': durationSeconds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory VoiceNote.fromJson(Map<String, dynamic> json) {
    return VoiceNote(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Voice Memo',
      filePath: json['filePath'] as String? ?? '',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
