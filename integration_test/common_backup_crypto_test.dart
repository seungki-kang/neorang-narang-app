import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('jesuslife/common_record_backup_v2');
  final key = base64UrlEncode(List.filled(32, 1)).replaceAll('=', '');
  const owner = '00000000-0000-4000-8000-000000000001';
  const payload = '{"version":2,"records":[],"synthetic":"테스트"}';
  Future<String?> crypt(String method, String data, {String? account, String? secret}) =>
      channel.invokeMethod<String>(method, {
        'key': secret ?? key, 'account': account ?? owner, 'data': data,
      });
  final denied = throwsA(isA<PlatformException>().having(
    (e) => e.code, 'fixed error', 'backup_crypto_failed',
  ));

  testWidgets('v2 roundtrip and nonce uniqueness', (_) async {
    final first = (await crypt('seal', payload))!;
    final second = (await crypt('seal', payload))!;
    expect(first, isNot(second));
    expect(base64Url.decode(base64Url.normalize(first)).take(4), [78, 78, 66, 50]);
    expect(await crypt('open', first), payload);
  });
  testWidgets('wrong account, key and tampering are rejected', (_) async {
    final envelope = (await crypt('seal', payload))!;
    await expectLater(crypt('open', envelope,
      account: '00000000-0000-4000-8000-000000000002'), denied);
    await expectLater(crypt('open', envelope,
      secret: base64UrlEncode(List.filled(32, 2)).replaceAll('=', '')), denied);
    final bytes = base64Url.decode(base64Url.normalize(envelope));
    bytes[20] ^= 1;
    await expectLater(crypt('open', base64UrlEncode(bytes).replaceAll('=', '')), denied);
  });
  testWidgets('legacy and oversized input are rejected', (_) async {
    await expectLater(crypt('open', base64UrlEncode(List.filled(70, 0)).replaceAll('=', '')), denied);
    await expectLater(crypt('seal', 'A' * 780001), denied);
  });
}
