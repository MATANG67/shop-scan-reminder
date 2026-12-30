import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_scan_reminder/models/shop_note.dart';
import 'package:shop_scan_reminder/models/storage_item.dart';
import 'package:shop_scan_reminder/services/note_repository.dart';
import 'package:shop_scan_reminder/services/pin_security_service.dart';
import 'package:shop_scan_reminder/services/storage_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('StorageRepository saves, finds by product name, and deletes', () async {
    final repo = StorageRepository();
    await repo.saveItem(StorageItem(
      id: 's1',
      name: 'chocolates',
      tag: 'Matang',
      stockQuantity: 100,
      imagePath: '',
    ));

    final found = await repo.findForProduct(productName: 'Chocolates');
    expect(found, isNotNull);
    expect(found!.stockQuantity, 100);

    await repo.deleteItem('s1');
    expect(await repo.loadItems(), isEmpty);
  });

  test('NoteRepository sorts pinned notes first', () async {
    final repo = NoteRepository();
    await repo.saveNote(ShopNote(id: 'n1', title: 'Normal', content: 'A'));
    await repo.saveNote(
      ShopNote(id: 'n2', title: 'Pinned', content: 'B', pinned: true),
    );
    final notes = await repo.loadNotes();
    expect(notes.first.id, 'n2');
  });

  test('PinSecurityService hashes, verifies, and clears PIN', () async {
    final service = PinSecurityService();
    expect(await service.isPinEnabled(), isFalse);
    await service.setPin('1234');
    expect(await service.isPinEnabled(), isTrue);
    expect(await service.verifyPin('1234'), isTrue);
    expect(await service.verifyPin('9999'), isFalse);
    await service.clearPin();
    expect(await service.isPinEnabled(), isFalse);
  });
}
