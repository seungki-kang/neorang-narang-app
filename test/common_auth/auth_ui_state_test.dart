import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/common_auth/neorang_narang_dev_login.dart';
import 'package:neorang_narang_app/main_common_auth.dart';
import 'neorang_narang_dev_login_test.dart' show FakeAuth;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('jesuslife/mobile_browser');
  final enabled = NeorangDevLogin.enabled && DevAuthPage.configurationValid;
  Future<void> mount(WidgetTester tester, FakeAuth client) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: DevAuthPage(embedded: true, accountMode: true, client: client),
    )));
    await tester.pumpAndSettle();
  }
  Future<void> callback(WidgetTester tester, {bool valid = true}) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall('returnUri', valid
          ? '${NeorangDevLogin.returnUri}?transaction=synthetic-transaction&code=${'b' * 43}'
          : '${NeorangDevLogin.returnUri}?transaction=unrelated&code=invalid')),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('signed-in button and stale handler cannot restart login; late callback is ignored', (tester) async {
    final client = FakeAuth();
    await mount(tester, client);
    final oldHandler = tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed!;
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    await callback(tester);
    expect(find.text('로그인 완료'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
    final callsBefore = List.of(client.calls);
    oldHandler();
    await tester.pumpAndSettle();
    await callback(tester, valid: false);
    expect(client.calls, callsBefore);
    expect(find.text('로그인되어 있습니다. 기록은 자동으로 업로드되지 않습니다.'), findsOneWidget);
    expect(find.textContaining('실패'), findsNothing);
  }, skip: !enabled);

  testWidgets('in-flight start is not duplicated and browser waiting is explicit', (tester) async {
    final held = Completer<void>();
    final client = FakeAuth()..holdStart = held.future;
    await mount(tester, client);
    final oldHandler = tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed!;
    await tester.tap(find.text('로그인'));
    await tester.pump();
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
    oldHandler();
    await tester.pump();
    expect(client.calls, ['start']);
    held.complete();
    await tester.pumpAndSettle();
    expect(find.text('브라우저에서 인증을 마친 뒤 앱으로 돌아오세요.'), findsOneWidget);
    expect(find.text('로그인 다시 시작'), findsOneWidget);
    expect(find.textContaining('현재 단계:'), findsNothing);
  }, skip: !enabled);

  testWidgets('explicit browser restart starts a new request instead of reporting an error', (tester) async {
    final client = FakeAuth();
    await mount(tester, client);
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그인 다시 시작'));
    await tester.pumpAndSettle();
    expect(client.calls, ['start', 'start']);
    expect(find.textContaining('실패'), findsNothing);
  }, skip: !enabled);

  test('callback-wait getter follows controller state without exposing secrets', () async {
    final login = NeorangDevLogin(
      client: FakeAuth(), openBrowser: (_) async {},
      createPkce: () => (verifier: 'v' * 43, challenge: 'c' * 43),
      now: () => DateTime.utc(2030),
    );
    expect(login.awaitingCallback, false);
    await login.login();
    expect(login.awaitingCallback, true);
    await login.handleCallback(NeorangDevLogin.returnUri.replace(queryParameters: {
      'transaction': 'synthetic-transaction', 'code': 'b' * 43,
    }));
    expect(login.awaitingCallback, false);
    expect(login.signedIn, true);
  }, skip: !NeorangDevLogin.enabled);
}
