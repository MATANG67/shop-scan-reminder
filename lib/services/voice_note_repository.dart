import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/voice_note.dart';

class VoiceNoteRepository {
  static const String storageKey = 'shop_scan_voice_notes_v1';

  Future<List<VoiceNote>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(VoiceNote.fromJson)
          .where((v) => v.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<VoiceNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(notes.map((v) => v.toJson()).toList()),
    );
  }

  Future<void> saveNote(VoiceNote note) async {
    final notes = await loadNotes();
    notes.insert(0, note);
    await _saveAll(notes);
  }

  Future<void> deleteNote(String id) async {
    final notes = await loadNotes();
    for (final n in notes) {
      if (n.id == id && n.filePath.isNotEmpty) {
        final f = File(n.filePath);
        if (await f.exists()) {
          await f.delete();
        }
      }
    }
    notes.removeWhere((n) => n.id == id);
    await _saveAll(notes);
  }
}
