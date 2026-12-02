import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/common_auth/neorang_cloud_backup_session.dart';
import 'package:neorang_narang_app/common_auth/neorang_narang_dev_login.dart';

class _Auth extends Fake implements NeorangAuthClient {}
class _Login extends NeorangDevLogin {
  _Login() : super(client: _Auth(), openBrowser: (_) async {},
    createPkce: () => (verifier: 'unused', challenge: 'unused'));
  NeorangAuthSession? current = NeorangAuthSession('synthetic', 'owner', DateTime(2099));
  @override
  NeorangAuthSession? get activeSession => current;
}

void main() {
  test('deletion binds the confirmed generation and verifies inactive status without granting', () async {
    final calls = <String>[];
    final session = NeorangCloudBackupSession(_Login(), request: (method, path, body, bearer) async {
      calls.add('$method $path');
      expect(bearer, 'synthetic');
      if (method == 'DELETE') expect(body, {'generation': 4});
      return {'generation': 4, 'active': false};
    });
    await session.revokeBackup(4);
    expect(calls, [
      'DELETE /api/v1/mobile/neorang-narang/backup-consent',
      'GET /api/v1/mobile/neorang-narang/backup-consent',
    ]);
    expect(session.consentActive, false);
  });

  test('old-generation reply cannot report a newer active consent as deleted', () async {
    var calls = 0;
    final session = NeorangCloudBackupSession(_Login(), request: (_, _, body, _) async {
      calls++;
      expect(body, {'generation': 4});
      return {'generation': 5, 'active': true};
    });
    await expectLater(session.revokeBackup(4), throwsStateError);
    expect(calls, 1);
  });

  test('consent reactivated during verification prevents success', () async {
    final session = NeorangCloudBackupSession(_Login(), request: (method, _, _, _) async =>
      method == 'DELETE' ? {'generation': 4, 'active': false} : {'generation': 5, 'active': true});
    await expectLater(session.revokeBackup(4), throwsStateError);
  });

  test('lost delete response is not treated as success; explicit same-generation retry is idempotent', () async {
    var loseReply = true;
    final targets = <int>[];
    final session = NeorangCloudBackupSession(_Login(), request: (method, _, body, _) async {
      if (method == 'DELETE') {
        targets.add(body!['generation'] as int);
        if (loseReply) throw StateError('communication_failed');
      }
      return {'generation': 4, 'active': false};
    });
    await expectLater(session.revokeBackup(4), throwsStateError);
    loseReply = false;
    await session.revokeBackup(4);
    expect(targets, [4, 4]);
  });

  test('invalid status and generation cannot become a deletion command', () async {
    var calls = 0;
    final session = NeorangCloudBackupSession(_Login(), request: (_, _, _, _) async {
      calls++;
      return {'generation': 0, 'active': true};
    });
    await expectLater(session.backupConsentStatus(), throwsStateError);
    await expectLater(session.revokeBackup(0), throwsStateError);
    expect(calls, 1);
  });

  test('session switch while delete is running discards the reply and skips verification', () async {
    final login = _Login();
    final reply = Completer<Map<String, dynamic>>();
    var calls = 0;
    final session = NeorangCloudBackupSession(login, request: (_, _, _, _) {
      calls++;
      return reply.future;
    });
    final pending = session.revokeBackup(4);
    final check = expectLater(pending, throwsStateError);
    login.current = NeorangAuthSession('different', 'other', DateTime(2099));
    reply.complete({'generation': 4, 'active': false});
    await check;
    expect(calls, 1);
  });
}
