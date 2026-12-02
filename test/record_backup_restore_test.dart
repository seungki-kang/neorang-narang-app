import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'history_recovery_repository_test.dart' show fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('restore preserves edits, deleted IDs and pending recovery', () async {
    final app = AppDatabase(databasePath: inMemoryDatabasePath);
    final db = await app.database;
    addTearDown(db.close);
    final store = SqliteCompletionRepository(app);
    final edited = fixture('existing', text: 'newer local value');
    await store.add(edited);
    await store.add(fixture('deleted'));
    await store.deleteById('deleted');
    await store.permanentlyDeleteTrash('deleted');
    await store.stageRecovery(CompletionRecovery(
      record: fixture('pending'), attemptedAt: DateTime(2026),
    ));

    final fresh = fixture('fresh');
    final batch = [fixture('existing'), fixture('deleted'), fixture('pending'), fresh];
    expect(await store.restoreMissing(batch), 1);
    expect(await store.restoreMissing(batch), 0);
    expect((await store.findById('existing'))!.toJson(), edited.toJson());
    expect((await store.findById('fresh'))!.toJson(), fresh.toJson());
    expect(await store.findById('deleted'), isNull);
    expect(await store.findById('pending'), isNull);
    expect((await store.listRecoveries()).single.record.id, 'pending');
  });
}
