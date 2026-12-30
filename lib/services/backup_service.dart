import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackupResult {
  final int keysCount;
  final int filesCount;

  const BackupResult({
    required this.keysCount,
    required this.filesCount,
  });
}

class BackupService {
  static const List<String> mediaFolders = [
    'product_images',
    'storage_images',
    'voice_notes',
    'payment_qr',
  ];

  static Future<Uint8List> createBackupBytes({
    required String appDocDirPath,
    required SharedPreferences prefs,
  }) async {
    final archive = Archive();
    final prefsMap = <String, dynamic>{};

    for (final key in prefs.getKeys()) {
      final val = prefs.get(key);
      if (val is String || val is int || val is double || val is bool) {
        prefsMap[key] = val;
      } else if (val is List<String>) {
        prefsMap[key] = val;
      }
    }

    final manifest = {
      'version': 1,
      'appDocDir': appDocDirPath,
      'exportedAt': DateTime.now().toIso8601String(),
      'prefs': prefsMap,
    };
    final jsonBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile('backup_data.json', jsonBytes.length, jsonBytes));

    final rootDir = Directory(appDocDirPath);
    if (await rootDir.exists()) {
      for (final folder in mediaFolders) {
        final sub = Directory('${rootDir.path}/$folder');
        if (!await sub.exists()) continue;
        await for (final entity in sub.list(recursive: false)) {
          if (entity is File) {
            final bytes = await entity.readAsBytes();
            final fileName = entity.uri.pathSegments.last;
            archive.addFile(
              ArchiveFile('media/$folder/$fileName', bytes.length, bytes),
            );
          }
        }
      }
    }

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded ?? const []);
  }

  static Future<BackupResult> restoreFromBytes({
    required Uint8List zipBytes,
    required String newAppDocDirPath,
    required SharedPreferences prefs,
  }) async {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    ArchiveFile? manifestFile;
    int filesRestored = 0;

    for (final file in archive) {
      if (!file.isFile) continue;
      if (file.name == 'backup_data.json') {
        manifestFile = file;
        continue;
      }
      if (file.name.startsWith('media/')) {
        final rel = file.name.substring('media/'.length);
        if (rel.contains('..') || rel.isEmpty) continue;
        final outFile = File('$newAppDocDirPath/$rel');
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);
        filesRestored++;
      }
    }

    if (manifestFile == null) {
      throw const FormatException('Invalid backup ZIP: missing backup_data.json');
    }

    final decoded = jsonDecode(
      utf8.decode(manifestFile.content as List<int>),
    );
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup manifest format');
    }

    final oldDocDir = decoded['appDocDir'] as String? ?? '';
    final rawPrefs = decoded['prefs'] as Map<String, dynamic>? ?? {};

    int keysRestored = 0;
    for (final entry in rawPrefs.entries) {
      final k = entry.key;
      final v = entry.value;
      if (v is String) {
        final rewritten = oldDocDir.isNotEmpty && newAppDocDirPath.isNotEmpty
            ? v.replaceAll(oldDocDir, newAppDocDirPath)
            : v;
        await prefs.setString(k, rewritten);
        keysRestored++;
      } else if (v is int) {
        await prefs.setInt(k, v);
        keysRestored++;
      } else if (v is double) {
        await prefs.setDouble(k, v);
        keysRestored++;
      } else if (v is bool) {
        await prefs.setBool(k, v);
        keysRestored++;
      } else if (v is List) {
        await prefs.setStringList(k, v.map((e) => '$e').toList());
        keysRestored++;
      }
    }

    return BackupResult(keysCount: keysRestored, filesCount: filesRestored);
  }

  static Future<File> exportBackupZipFile() async {
    final prefs = await SharedPreferences.getInstance();
    final docDir = await getApplicationDocumentsDirectory();
    final bytes = await createBackupBytes(
      appDocDirPath: docDir.path,
      prefs: prefs,
    );
    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final out = File('${tempDir.path}/shop_scan_backup_$ts.zip');
    await out.writeAsBytes(bytes);
    return out;
  }

  static Future<BackupResult> importBackupZipBytes(Uint8List zipBytes) async {
    final prefs = await SharedPreferences.getInstance();
    final docDir = await getApplicationDocumentsDirectory();
    return restoreFromBytes(
      zipBytes: zipBytes,
      newAppDocDirPath: docDir.path,
      prefs: prefs,
    );
  }
}
