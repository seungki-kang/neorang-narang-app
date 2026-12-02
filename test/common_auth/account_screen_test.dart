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

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('account screen scrolls on a small display and returns to its caller', (tester) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = FakeAuth();
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
        child: child!,
      ),
      home: Builder(builder: (context) => Scaffold(body: TextButton(
        onPressed: () => Navigator.push<void>(context, MaterialPageRoute<void>(
          builder: (_) => DevAuthPage(accountMode: true, client: client),
        )),
        child: const Text('계정 열기'),
      ))),
    ));
    await tester.tap(find.text('계정 열기'));
    await tester.pumpAndSettle();
    expect(find.text('내 계정'), findsOneWidget);
    expect(find.text('로그인 및 백업'), findsOneWidget);
    expect(find.textContaining('현재 단계:'), findsNothing);
    await tester.ensureVisible(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('로그아웃').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(client.calls, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('계정 열기'), findsOneWidget);
  });

  testWidgets('backup navigation keeps the signed-in account screen alive', (tester) async {
    final client = FakeAuth();
    await tester.pumpWidget(MaterialApp(home: DevAuthPage(
      accountMode: true,
      client: client,
      backupBuilder: (_) => Scaffold(appBar: AppBar(), body: const Text('백업 시험 화면')),
    )));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, '내 기록 백업 및 복원');
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall('returnUri',
        '${NeorangDevLogin.returnUri}?transaction=synthetic-transaction&code=${'b' * 43}')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('로그인 완료'), findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('백업 시험 화면'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('로그인되어 있습니다. 기록은 자동으로 업로드되지 않습니다.'), findsOneWidget);
    expect(client.calls, ['start', 'exchange', 'session']);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
  }, skip: !enabled || !const bool.fromEnvironment('NN_INTEGRATED_BACKUP'));
}
