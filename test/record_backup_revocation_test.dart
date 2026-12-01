import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/main.dart';
import 'package:neorang_narang_app/mobile/record_backup_session.dart';

class _Session implements RecordBackupSession, RecordBackupRevocation {
  bool signedIn = true;
  bool failDelete = false;
  final deleted = <int>[];
  @override
  String? get account => 'synthetic-owner';
  @override
  bool get loggedIn => signedIn;
  @override
  int? generation;
  @override
  bool consentActive = false;
  @override
  Future<void> grant() async => throw StateError('must not grant');
  @override
  Future<Map<String, dynamic>> recordBackup(String method, {Map<String, dynamic>? body}) async =>
      throw StateError('must not read or upload records');
  @override
  Future<({int generation, bool active})> backupConsentStatus() async => (generation: 4, active: true);
  @override
  Future<void> revokeBackup(int generation) async {
    deleted.add(generation);
    if (failDelete) throw StateError('communication_failed');
  }
}

void main() {
  const button = '백업 동의 철회 · 서버 사본 삭제';
  const confirm = '철회하고 서버 사본 삭제';
  Future<void> mount(WidgetTester tester, _Session session) async {
    await tester.pumpWidget(MaterialApp(home: RecordBackupPage(session: session)));
    await tester.ensureVisible(find.text(button));
    await tester.tap(find.text(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(confirm), findsOneWidget);
  }

  testWidgets('cancel never issues a deletion', (tester) async {
    final session = _Session();
    await mount(tester, session);
    expect(find.textContaining('기기의 문답 기록은 유지됩니다.'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(session.deleted, isEmpty);
  });

  testWidgets('confirmation deletes only the confirmed generation and needs no local database', (tester) async {
    final session = _Session();
    await mount(tester, session);
    await tester.tap(find.text(confirm));
    await tester.pumpAndSettle();
    expect(session.deleted, [4]);
    expect(find.text('백업 동의 철회 및 서버 사본 삭제를 확인했습니다. 기기 기록은 유지됩니다.'), findsOneWidget);
  });

  testWidgets('account switch during confirmation prevents deletion', (tester) async {
    final session = _Session();
    await mount(tester, session);
    session.signedIn = false;
    await tester.tap(find.text(confirm));
    await tester.pumpAndSettle();
    expect(session.deleted, isEmpty);
  });

  testWidgets('network failure never claims successful deletion', (tester) async {
    final session = _Session()..failDelete = true;
    await mount(tester, session);
    await tester.tap(find.text(confirm));
    await tester.pumpAndSettle();
    expect(find.textContaining('서버에 연결하지 못했습니다.'), findsOneWidget);
    expect(find.textContaining('삭제를 확인했습니다.'), findsNothing);
  });
}
