import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/main.dart';
import 'package:neorang_narang_app/mobile/mobile_sync.dart';
import 'package:neorang_narang_app/mobile/record_backup_session.dart';
import 'package:sqflite/sqflite.dart';

class _UnusedDatabase extends Fake implements Database {}

class _Session extends MobileSync implements RecordBackupSession {
  _Session({this.signedIn = true})
    : super(_UnusedDatabase(), (_, _, _, _) async => <String, dynamic>{}) {
    account = 'test-account';
  }

  final bool signedIn;

  @override
  bool get loggedIn => signedIn;

  @override
  Future<Map<String, dynamic>> recordBackup(
    String method, {
    Map<String, dynamic>? body,
  }) async => {'envelope': 'test-envelope'};
}

void main() {
  testWidgets('restore prompts for login when the session has expired', (
    tester,
  ) async {
    final session = _Session(signedIn: false);
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.tap(find.text('내 기록 복원'));
    await tester.pumpAndSettle();
    expect(find.text('이전 화면으로 돌아가 다시 로그인하세요.'), findsOneWidget);
  });

  testWidgets('failed decryption gives key guidance without offering restore', (
    tester,
  ) async {
    final session = _Session();
    addTearDown(session.dispose);
    const channel = MethodChannel('jesuslife/common_record_backup_v2');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'open');
      throw PlatformException(code: 'backup_crypto_failed');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.enterText(find.byType(TextField), List.filled(43, 'A').join());
    await tester.tap(find.text('내 기록 복원'));
    await tester.pumpAndSettle();
    expect(find.textContaining('백업할 때 보관한 복구 키'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
