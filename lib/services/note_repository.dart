import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shop_note.dart';

class NoteRepository {
  static const String storageKey = 'shop_scan_notes_v1';

  Future<List<ShopNote>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final notes = decoded
          .whereType<Map<String, dynamic>>()
          .map(ShopNote.fromJson)
          .where((n) => n.id.isNotEmpty)
          .toList();
      notes.sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return notes;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<ShopNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(notes.map((n) => n.toJson()).toList()),
    );
  }

  Future<void> saveNote(ShopNote note) async {
    final notes = await loadNotes();
    final idx = notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      notes[idx] = note;
    } else {
      notes.insert(0, note);
    }
    await _saveAll(notes);
  }

  Future<void> deleteNote(String id) async {
    final notes = await loadNotes();
    notes.removeWhere((n) => n.id == id);
    await _saveAll(notes);
  }
}
