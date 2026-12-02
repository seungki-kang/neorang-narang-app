import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/common_auth/auth_session_store.dart';
import 'package:neorang_narang_app/common_auth/neorang_narang_dev_login.dart';
import 'package:neorang_narang_app/main_common_auth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const vault = MethodChannel('jesuslife/session_vault');
  const browser = MethodChannel('jesuslife/mobile_browser');
  final enabled = NeorangDevLogin.enabled && AndroidAuthSessionStore.enabled &&
      DevAuthPage.configurationValid;
  String? saved;
  late List<String> calls;

  setUp(() {
    saved = null;
    calls = [];

    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(vault, (call) async {
      calls.add(call.method);
      if (call.method == 'read') return saved;
      if (call.method == 'clear') { saved = null; return null; }
      throw StateError('Unexpected synthetic vault write');
    });
    messenger.setMockMethodCallHandler(browser, (_) async => null);
  });
  tearDown(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(vault, null);
    messenger.setMockMethodCallHandler(browser, null);

  });
  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DevAuthPage(accountMode: true)));
    await tester.pumpAndSettle();
  }

  testWidgets('automatic restore identifies missing saved session', (tester) async {
    await mount(tester);
    expect(find.text('저장된 로그인 정보가 없습니다. 로그인해주세요.'), findsOneWidget);
    expect(find.textContaining('유효기간이 만료'), findsNothing);
    expect(calls, ['read']);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNotNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android), skip: !enabled);

  testWidgets('automatic restore reports expiry only after expired data is cleared', (tester) async {
    saved = jsonEncode({
      'version': 1, 'credential': 'synthetic-only', 'account': 'synthetic-only',
      'expires': DateTime.utc(2000).toIso8601String(), 'logout_pending': false,
    });
    await mount(tester);
    expect(find.text('로그인 유효기간이 만료됐습니다. 다시 로그인해주세요.'), findsOneWidget);
    expect(find.textContaining('저장된 로그인 정보가 없습니다'), findsNothing);
    expect(calls, ['read', 'clear']);
    expect(saved, isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android), skip: !enabled);

  testWidgets('invalid stored data is an error rather than absence or expiry', (tester) async {
    saved = 'synthetic-invalid-json';
    await mount(tester);
    expect(find.textContaining('저장된 로그인 상태를 불러오지 못했습니다'), findsOneWidget);
    expect(find.textContaining('유효기간이 만료'), findsNothing);
    expect(find.textContaining('저장된 로그인 정보가 없습니다'), findsNothing);
    expect(calls, ['read', 'clear']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android), skip: !enabled);
}
