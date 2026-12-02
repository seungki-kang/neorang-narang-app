import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/main.dart';
import 'package:neorang_narang_app/mobile/record_backup_session.dart';
import 'history_recovery_repository_test.dart' show fixture;

// Widget tests use immediate memory reads. Native SQLite restore semantics are
// exercised separately in record_backup_restore_test.dart.
class _Records extends Fake implements CompletionStore {
  final records = [fixture('synthetic-record')];
  @override
  Future<List<CompletionRecord>> loadAll() async => List.of(records);
}

class _Session implements RecordBackupSession {
  final calls = <String>[];
  @override
  String? get account => '00000000-0000-4000-8000-000000000001';
  @override
  bool get loggedIn => true;
  @override
  int? generation;
  @override
  bool consentActive = false;
  @override
  Future<void> grant() async {
    calls.add('grant');
    generation = 1;
    consentActive = true;
  }
  @override
  Future<Map<String, dynamic>> recordBackup(
    String method, {Map<String, dynamic>? body}
  ) async {
    calls.add(method);
    if (method == 'GET') throw StateError('backup_not_found');
    expect(body!['generation'], 1);
    expect(body['base_revision'], 0);
    expect(body['envelope'], 'synthetic-ciphertext');
    expect(body.keys, unorderedEquals(['generation', 'base_revision', 'envelope']));
    return {'generation': 1, 'revision': 1};
  }
}

// The busy LinearProgressIndicator intentionally never settles while a dialog
// awaits input. Wait for a UI condition using bounded frames, not pumpAndSettle.
Future<void> waitForUi(WidgetTester tester, bool Function() ready) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (ready()) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  fail('Expected backup UI condition was not reached');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = _Records();
  setUpAll(() {
    completionRepository = store;
  });

  testWidgets('cancel selection does not upload or change local record', (tester) async {
    final session = _Session();
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.tap(find.text('내 기록 백업'));
    await waitForUi(tester, () => find.text('백업할 기록 선택').evaluate().isNotEmpty);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '선택 확인')).onPressed, isNull);
    await tester.tap(find.text('취소'));
    await waitForUi(tester, () => find.byType(AlertDialog).evaluate().isEmpty &&
        find.byType(LinearProgressIndicator).evaluate().isEmpty);
    expect(session.calls, isEmpty);
    expect((await store.loadAll()).single.id, 'synthetic-record');
  });

  Future<void> openKey(WidgetTester tester, _Session session) async {
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.tap(find.text('내 기록 백업'));
    await waitForUi(tester, () => find.text('백업할 기록 선택').evaluate().isNotEmpty);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('선택 확인'));
    await waitForUi(tester, () => find.text('복구 키 보관').evaluate().isNotEmpty);
  }

  testWidgets('copy feedback does not acknowledge storage or upload; cancel keeps local records', (tester) async {
    final session = _Session();
    var copies = 0;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copies++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await openKey(tester, session);
    expect(copies, 0);
    await tester.ensureVisible(find.text('복구 키 복사'));
    await tester.tap(find.text('복구 키 복사'));
    await waitForUi(tester, () => find.textContaining('복구 키를 복사했습니다.').evaluate().isNotEmpty);
    expect(copies, 1);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '백업 시작')).onPressed, isNull);
    expect(session.calls, isEmpty);
    await tester.tap(find.text('취소'));
    await waitForUi(tester, () => find.byType(AlertDialog).evaluate().isEmpty &&
        find.byType(LinearProgressIndicator).evaluate().isEmpty);
    expect(session.calls, isEmpty);
    expect((await store.loadAll()).single.id, 'synthetic-record');
  });

  testWidgets('failed key copy provides manual storage guidance without uploading', (tester) async {
    final session = _Session();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') throw PlatformException(code: 'synthetic-copy-failed');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await openKey(tester, session);
    await tester.ensureVisible(find.text('복구 키 복사'));
    await tester.tap(find.text('복구 키 복사'));
    await waitForUi(tester, () => find.textContaining('복사하지 못했습니다.').evaluate().isNotEmpty);
    expect(find.textContaining('복구 키를 복사했습니다.'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '백업 시작')).onPressed, isNull);
    expect(session.calls, isEmpty);
    await tester.tap(find.text('취소'));
    await waitForUi(tester, () => find.byType(AlertDialog).evaluate().isEmpty &&
        find.byType(LinearProgressIndicator).evaluate().isEmpty);
  });

  testWidgets('lost-key guidance never starts consent or backup', (tester) async {
    final session = _Session();
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.ensureVisible(find.text('복구 키를 잃어버렸나요?'));
    await tester.tap(find.text('복구 키를 잃어버렸나요?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('서버에서 키를 찾아드릴 수 없습니다.'), findsOneWidget);
    expect(session.calls, isEmpty);
  });

  testWidgets('only encrypted selected payload is uploaded after explicit consent', (tester) async {
    final session = _Session();
    const channel = MethodChannel('jesuslife/common_record_backup_v2');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var seals = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'seal');
      final args = Map<String, dynamic>.from(call.arguments as Map);
      expect((args['key'] as String).length, 43);
      expect(args['account'], session.account);
      final payload = jsonDecode(args['data'] as String) as Map;
      expect(payload['version'], 2);
      expect((payload['records'] as List).single['id'], 'synthetic-record');
      expect(session.calls, isEmpty);
      seals++;
      return 'synthetic-ciphertext';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.tap(find.text('내 기록 백업'));
    await waitForUi(tester, () => find.text('백업할 기록 선택').evaluate().isNotEmpty);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('선택 확인'));
    await waitForUi(tester, () => find.text('복구 키 보관').evaluate().isNotEmpty);
    expect(session.calls, isEmpty);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, '백업 시작')).onPressed, isNull);
    expect(seals, 0);
    await tester.ensureVisible(find.text('복구 키를 안전한 곳에 보관했습니다'));
    await tester.tap(find.text('복구 키를 안전한 곳에 보관했습니다'));
    await tester.pump();
    await tester.ensureVisible(find.text('백업 시작'));
    await tester.tap(find.text('백업 시작'));
    await waitForUi(tester, () => find.text('선택한 기록을 백업했습니다.').evaluate().isNotEmpty);
    expect(seals, 1);
    expect(session.calls, ['grant', 'GET', 'PUT']);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect((await store.loadAll()).single.id, 'synthetic-record');
  });
}
