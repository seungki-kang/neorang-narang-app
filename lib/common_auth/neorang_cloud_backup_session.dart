import '../mobile/mobile_sync.dart' show MobileRequest;
import '../mobile/mobile_transport.dart';
import '../mobile/record_backup_session.dart';
import 'neorang_narang_dev_login.dart';

/// A single captured common session; never reads legacy MobileSync credentials.
class NeorangCloudBackupSession implements RecordBackupSession, RecordBackupRevocation {
  NeorangCloudBackupSession(this.login, {MobileRequest? request})
      : _session = login.activeSession,
        _request = request ?? mobileRequest;

  final NeorangDevLogin login;
  final NeorangAuthSession? _session;
  final MobileRequest _request;
  static const _prefix = '/api/v1/mobile/neorang-narang';
  @override
  int? generation;
  @override
  bool consentActive = false;
  @override
  String? get account => _session?.accountId;
  @override
  bool get loggedIn =>
      _session != null && identical(login.activeSession, _session);

  Future<Map<String, dynamic>> _call(
      String method, String path, Map<String, dynamic>? body) async {
    if (!loggedIn) throw StateError('login_required');
    final reply = await _request(method, '$_prefix/$path', body, _session!.credential);
    if (!loggedIn) throw StateError('login_required');
    return reply;
  }

  @override
  Future<void> grant() async {
    final reply = await _call('POST', 'backup-consent', null);
    final value = reply['generation'];
    if (reply['active'] != true || value is! int || value < 1) {
      throw StateError('backup_consent_required');
    }
    generation = value;
    consentActive = true;
  }

  ({int generation, bool active}) _consent(Map<String, dynamic> reply) {
    final value = reply['generation'];
    final active = reply['active'];
    if (value is! int || value < 0 || active is! bool || (active && value == 0)) {
      throw StateError('backup_state_changed');
    }
    return (generation: value, active: active);
  }

  @override
  Future<({int generation, bool active})> backupConsentStatus() async {
    final status = _consent(await _call('GET', 'backup-consent', null));
    generation = status.generation;
    consentActive = status.active;
    return status;
  }

  @override
  Future<void> revokeBackup(int generation) async {
    if (generation < 1) throw StateError('backup_state_changed');
    // Bind every request to the generation explicitly confirmed by the user.
    // Never retry against a newer generation or grant consent automatically.
    final result = _consent(await _call('DELETE', 'backup-consent', {
      'generation': generation,
    }));
    if (result.generation != generation || result.active) {
      throw StateError('backup_state_changed');
    }
    // A lost response or a failed verification must not report completion.
    final checked = await backupConsentStatus();
    if (checked.generation != generation || checked.active) {
      throw StateError('backup_state_changed');
    }
  }

  @override
  Future<Map<String, dynamic>> recordBackup(
      String method, {Map<String, dynamic>? body}) =>
      _call(method, 'record-backup', body);
}
