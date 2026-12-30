import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/services/backup_service.dart';

void main() {
  test('BackupService exports and restores SharedPreferences and media ZIP',
      () async {
    final oldDir = await Directory.systemTemp.createTemp('backup_old_');
    final newDir = await Directory.systemTemp.createTemp('backup_new_');
    try {
      final prodDir = Directory('${oldDir.path}/product_images');
      await prodDir.create(recursive: true);
      final imgFile = File('${prodDir.path}/biscuit.jpg');
      await imgFile.writeAsBytes([1, 2, 3, 4, 5]);

      SharedPreferences.setMockInitialValues({
        'shop_scan_products_v1': '[{"id":"1","imagePath":"${imgFile.path}"}]',
        'shop_scan_reminders_interval_min': 10,
      });
      final oldPrefs = await SharedPreferences.getInstance();

      final zipBytes = await BackupService.createBackupBytes(
        appDocDirPath: oldDir.path,
        prefs: oldPrefs,
      );
      expect(zipBytes, isNotEmpty);

      SharedPreferences.setMockInitialValues({});
      final newPrefs = await SharedPreferences.getInstance();

      final res = await BackupService.restoreFromBytes(
        zipBytes: zipBytes,
        newAppDocDirPath: newDir.path,
        prefs: newPrefs,
      );
      expect(res.keysCount, 2);
      expect(res.filesCount, 1);
      expect(
        newPrefs.getString('shop_scan_products_v1'),
        contains('${newDir.path}/product_images/biscuit.jpg'),
      );
      expect(
        await File('${newDir.path}/product_images/biscuit.jpg').exists(),
        isTrue,
      );
    } finally {
      await oldDir.delete(recursive: true);
      await newDir.delete(recursive: true);
    }
  });
}
