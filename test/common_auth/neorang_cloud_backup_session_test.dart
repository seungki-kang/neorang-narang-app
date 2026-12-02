import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/common_auth/neorang_cloud_backup_session.dart';
import 'package:neorang_narang_app/common_auth/neorang_narang_dev_login.dart';

class _Auth extends Fake implements NeorangAuthClient {}

class _Login extends NeorangDevLogin {
  _Login() : super(
    client: _Auth(),
    openBrowser: (_) async {},
    createPkce: () => (verifier: 'unused', challenge: 'unused'),
  );
  NeorangAuthSession? current;
  @override
  NeorangAuthSession? get activeSession => current;
}

void main() {
  test('uses captured common credential and dedicated backup consent path', () async {
    final login = _Login()
      ..current = NeorangAuthSession('test-credential', 'test-owner', DateTime(2099));
    final calls = <String>[];
    final session = NeorangCloudBackupSession(login,
      request: (method, path, body, bearer) async {
        expect(bearer, 'test-credential');
        calls.add('$method $path');
        return path.endsWith('backup-consent')
            ? {'active': true, 'generation': 2}
            : {'generation': 2, 'revision': 1, 'envelope': 'ciphertext'};
      });
    expect(calls, isEmpty);
    await session.grant();
    expect(session.generation, 2);
    await session.recordBackup('GET');
    expect(calls, [
      'POST /api/v1/mobile/neorang-narang/backup-consent',
      'GET /api/v1/mobile/neorang-narang/record-backup',
    ]);
  });

  test('logout or a new same-account session invalidates the captured adapter', () async {
    final login = _Login()
      ..current = NeorangAuthSession('old', 'owner', DateTime(2099));
    final session = NeorangCloudBackupSession(login, request: (_, _, _, _) async {
      fail('Invalidated adapter must not make a request');
    });
    login.current = NeorangAuthSession('new', 'owner', DateTime(2099));
    expect(session.loggedIn, false);
    await expectLater(session.recordBackup('GET'), throwsStateError);
  });

  test('session change during request discards its response', () async {
    final login = _Login()
      ..current = NeorangAuthSession('old', 'owner', DateTime(2099));
    final reply = Completer<Map<String, dynamic>>();
    final session = NeorangCloudBackupSession(login,
      request: (_, _, _, _) => reply.future);
    final pending = session.recordBackup('GET');
    final check = expectLater(pending, throwsStateError);
    login.current = null;
    reply.complete({'envelope': 'must not reach restore'});
    await check;
  });
}
