part of '../main.dart';

class RecordBackupPage extends StatefulWidget {
  const RecordBackupPage({super.key, required this.session});
  final RecordBackupSession session;

  @override
  State<RecordBackupPage> createState() => _RecordBackupPageState();
}

class _RecordBackupPageState extends State<RecordBackupPage> {
  static const _crypto = MethodChannel('jesuslife/common_record_backup_v2');
  final _keyInput = TextEditingController();
  bool _busy = false;
  String _message = '';

  @override
  void dispose() {
    _keyInput.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(String) operation) async {
    final owner = widget.session.account;
    if (_busy) return;
    if (owner == null || !widget.session.loggedIn) {
      setState(() => _message = _loginMessage);
      return;
    }
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      await operation(owner);
    } catch (error) {
      if (mounted) setState(() => _message = _failureMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static const _loginMessage = '이전 화면으로 돌아가 다시 로그인하세요.';

  String _failureMessage(Object error) {
    if (error is StateError) {
      switch (error.message) {
        case 'login_required':
          return _loginMessage;
        case 'invalid_backup_key':
          return '복구 키 43자를 빠짐없이 입력하세요.';
        case 'backup_open_failed':
          return '백업을 열 수 없습니다. 백업할 때 보관한 복구 키를 다시 확인하세요.';
        case 'backup_not_found':
          return '이 계정의 백업을 찾을 수 없습니다. 백업할 때 사용한 계정인지 확인하세요.';
        case 'backup_access_denied':
          return '이 계정에서는 백업을 불러올 수 없습니다. 백업할 때 사용한 계정인지 확인하세요.';
        case 'invalid_backup_version':
          return '이 화면에서 만든 새 백업만 복원할 수 있습니다.';
        case 'backup_state_changed':
          return '백업 상태가 변경됐거나 삭제 확인을 마치지 못했습니다. 연결을 확인한 뒤 삭제를 다시 확인하세요.';
        case 'communication_failed':
          return '서버에 연결하지 못했습니다. 연결을 확인한 뒤 다시 시도하세요.';
      }
    }
    return '작업을 완료하지 못했습니다. 잠시 후 다시 시도하세요.';
  }

  Future<String> _openBackup(String key, String owner, String envelope, {required bool legacy}) async {
    final method = legacy ? 'openV1' : 'open';
    try {
      return await _crypt(method, key, owner, envelope);
    } on PlatformException catch (error) {
      if (error.code == 'backup_crypto_failed') {
        throw StateError('backup_open_failed');
      }
      rethrow;
    }
  }

  bool _sameSession(String owner) => mounted &&
      widget.session.loggedIn && widget.session.account == owner;

  Future<bool> _confirm(String title, Widget content, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: content),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('취소')),
            FilledButton(onPressed: () => Navigator.pop(dialog, true),
              child: Text(action)),
          ],
        ),
      ) == true;

  Future<String> _crypt(String method, String key, String owner, String data) async {
    final result = await _crypto.invokeMethod<String>(method, {
      'key': key, 'account': owner, 'data': data,
    }).timeout(const Duration(seconds: 20));
    if (result == null) throw StateError('backup_crypto_failed');
    return result;
  }

  Future<bool> _chooseBackupRecords(
      List<CompletionRecord> records, Set<String> selected) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => StatefulBuilder(builder: (dialog, update) => AlertDialog(
          title: const Text('백업할 기록 선택'),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('선택한 완료 기록의 이름·서명 시각·은혜 기록을 암호화해 서버에 저장합니다.'),
              Text('${selected.length}건 선택됨'),
              for (final record in records)
                CheckboxListTile(
                  value: selected.contains(record.id),
                  title: Text(record.courseTitle),
                  subtitle: Text(record.completedAt.toLocal().toString()),
                  onChanged: (value) => update(() {
                    if (value == true) {
                      selected.add(record.id);
                    } else {
                      selected.remove(record.id);
                    }
                  }),
                ),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('취소')),
            FilledButton(
              onPressed: selected.isEmpty ? null : () => Navigator.pop(dialog, true),
              child: const Text('선택 확인'),
            ),
          ],
        )),
      ) == true;

  Future<bool> _confirmRecoveryKey(String key) async {
    var saved = false;
    var copying = false;
    var copyMessage = '';
    return await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(builder: (dialog, update) => AlertDialog(
        title: const Text('복구 키 보관'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('같은 계정과 이 키가 있어야 복원할 수 있습니다. 서버에서 키를 찾아드릴 수 없습니다.'),
            const SizedBox(height: 12),
            SelectableText(key),
            TextButton.icon(
              onPressed: copying ? null : () async {
                update(() { copying = true; copyMessage = ''; });
                var message = '복구 키를 복사했습니다. 안전한 곳에 따로 보관하세요.';
                try {
                  await Clipboard.setData(ClipboardData(text: key))
                      .timeout(const Duration(seconds: 5));
                } catch (_) {
                  message = '복사하지 못했습니다. 키를 직접 선택해 안전한 곳에 보관하세요.';
                }
                if (dialog.mounted) {
                  update(() { copying = false; copyMessage = message; });
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('복구 키 복사'),
            ),
            if (copyMessage.isNotEmpty) Text(copyMessage),
            const Text('이 창을 닫으면 새 키를 다시 볼 수 없습니다. 새 백업이 완료되기 전까지 기존 키도 보관하세요.'),
            CheckboxListTile(
              value: saved,
              title: const Text('복구 키를 안전한 곳에 보관했습니다'),
              onChanged: (value) => update(() => saved = value == true),
            ),
            const Text('백업 시작을 누르면 선택한 기록의 암호화 업로드에 동의합니다.'),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('취소')),
          FilledButton(
            onPressed: saved && !copying ? () => Navigator.pop(dialog, true) : null,
            child: const Text('백업 시작'),
          ),
        ],
      )),
    ) == true;
  }

  Future<void> _backup(String owner) async {
    final records = await completionRepository.loadAll();
    if (!_sameSession(owner)) return;
    if (records.isEmpty) {
      setState(() => _message = '백업할 완료 기록이 없습니다.');
      return;
    }
    final selected = <String>{};
    final confirmed = await _chooseBackupRecords(records, selected);
    if (!confirmed || !_sameSession(owner) || selected.isEmpty) return;
    final key = randomSecret();
    final saved = await _confirmRecoveryKey(key);
    if (!saved || !_sameSession(owner)) return;
    final payload = jsonEncode({
      'version': 2,
      'records': records.where((r) => selected.contains(r.id)).map((r) => r.toJson()).toList(),
    });
    if (utf8.encode(payload).length > 780000) throw StateError('backup_too_large');
    final envelope = await _crypt('seal', key, owner, payload);
    if (!_sameSession(owner)) return;
    await widget.session.grant();
    if (!_sameSession(owner)) return;
    final generation = widget.session.generation;
    if (!widget.session.consentActive || generation == null) {
      throw StateError('backup_consent_required');
    }
    var baseRevision = 0;
    try {
      final existing = await widget.session.recordBackup('GET');
      if (!mounted || !_sameSession(owner)) return;

      final revision = existing['revision'];
      if (existing['generation'] != generation ||
          revision is! int ||
          revision < 1) {
        throw StateError('backup_state_changed');
      }
      baseRevision = revision;
    } on StateError catch (error) {
      if (error.message != 'backup_not_found') rethrow;
    }

    if (!mounted || !_sameSession(owner)) return;
    if (baseRevision > 0) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('기존 백업을 교체할까요?'),
          content: const Text(
            '이번에 선택한 기록으로 기존 백업을 교체합니다. '
            '선택하지 않은 기록은 새 백업에 포함되지 않습니다.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('교체'),
            ),
          ],
        ),
      );
      if (replace != true) return;
    }

    if (!mounted || !_sameSession(owner)) return;
    if (!widget.session.consentActive ||
        widget.session.generation != generation) {
      throw StateError('backup_state_changed');
    }

    await widget.session.recordBackup('PUT', body: {
      'generation': generation,
      'base_revision': baseRevision,
      'envelope': envelope,
    });
    if (mounted) setState(() => _message = '선택한 기록을 백업했습니다.');
  }

  Future<void> _restore(String owner, {bool legacy = false}) async {
    final key = _keyInput.text.trim();
    _keyInput.clear();
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(key)) {
      throw StateError('invalid_backup_key');
    }
    final reply = await widget.session.recordBackup('GET');
    if (!_sameSession(owner)) return;
    final data = jsonDecode(await _openBackup(key, owner, reply['envelope'] as String, legacy: legacy))
        as Map<String, dynamic>;
    if (data['version'] != (legacy ? 1 : 2)) throw StateError('invalid_backup_version');
    final records = <CompletionRecord>[];
    final ids = <String>{};
    for (final raw in data['records'] as List<dynamic>) {
      final map = raw as Map<String, dynamic>;
      if (map['participationMode'] != 'solo' && map['participationMode'] != 'together') {
        throw StateError('invalid_backup_record');
      }
      final record = CompletionRecord.fromJson(map);
      if (record.id.isEmpty || !ids.add(record.id) ||
          ![1, 2].contains(record.courseNumber) ||
          (record.participationMode == ParticipationMode.together &&
              record.partnerSignedAt == null)) {
        throw StateError('invalid_backup_record');
      }
      records.add(record);
    }
    if (!_sameSession(owner)) return;
    final confirmed = await _confirm('내 기록 복원',
      Text('백업 기록 ${records.length}건을 확인했습니다. 이 기기에 이미 있거나 삭제된 기록은 건너뜁니다.'),
      '복원');
    if (!confirmed || !_sameSession(owner)) return;
    final store = completionRepository;
    if (store is! SqliteCompletionRepository) throw StateError('storage_unavailable');
    final count = await store.restoreMissing(records);
    if (mounted) setState(() => _message = '$count건 복원했습니다. ${records.length - count}건은 건너뛰었습니다.');
  }

  Future<void> _revoke(String owner) async {
    final session = widget.session;
    if (session is! RecordBackupRevocation) return;
    final revocation = session as RecordBackupRevocation;
    final status = await revocation.backupConsentStatus();
    if (!_sameSession(owner)) return;
    if (status.generation == 0) {
      setState(() => _message = '이 계정에는 철회할 백업 동의가 없습니다.');
      return;
    }
    final confirmed = await _confirm(
      '백업 동의 철회 · 서버 사본 삭제',
      const Text('현재 로그인 계정의 너랑나랑 백업 동의를 철회하고 서버 백업 사본을 삭제합니다. '
          '기기의 문답 기록은 유지됩니다. 삭제한 서버 백업은 복구 키로도 복원할 수 없습니다. '
          '네트워크 오류가 나면 완료로 간주하지 말고 다시 확인하세요.'),
      '철회하고 서버 사본 삭제',
    );
    if (!confirmed || !_sameSession(owner)) return;
    await revocation.revokeBackup(status.generation);
    if (!_sameSession(owner)) return;
    setState(() => _message = '백업 동의 철회 및 서버 사본 삭제를 확인했습니다. 기기 기록은 유지됩니다.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('내 기록 백업 및 복원')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('개발용 서버에서 시험하는 기능입니다. 테스트 기록만 사용하세요.'),
      const Text('기기의 기록은 그대로 두고 현재 로그인 계정으로 새 백업을 만듭니다. 이전 계정의 백업은 자동 이전하지 않습니다.'),
      FilledButton(onPressed: _busy ? null : () => _run(_backup),
        child: const Text('내 기록 백업')),
      TextField(controller: _keyInput, obscureText: true,
        autocorrect: false, enableSuggestions: false, enabled: !_busy,
        decoration: const InputDecoration(
          labelText: '복구 키',
          helperText: '백업할 때 보관한 키 43자를 입력하세요.\n복원을 시작하면 입력란이 비워집니다.',
          helperMaxLines: 3,
        )),
      OutlinedButton(onPressed: _busy ? null : () => _run(_restore),
        child: const Text('내 기록 복원')),
      TextButton(
        onPressed: _busy ? null : () => _run((owner) => _restore(owner, legacy: true)),
        child: const Text('이전 형식(v1) 백업 복원'),
      ),
      const ExpansionTile(
        title: Text('복구 키를 잃어버렸나요?'),
        childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Text('서버에서 키를 찾아드릴 수 없습니다. '
            '이 기기에 기록이 남아 있다면 새 백업을 만들고 새 키를 보관할 수 있습니다. '
            '새 백업은 기존 서버 백업을 교체하므로 포함할 기록을 먼저 확인하세요.')],
      ),
      if (widget.session is RecordBackupRevocation) ...[
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: _busy ? null : () => _run(_revoke),
          child: const Text('백업 동의 철회 · 서버 사본 삭제'),
        ),
        const Text('삭제 대상은 현재 계정의 서버 백업입니다. 기기 기록은 유지됩니다. '
            '오류 후에는 같은 버튼으로 상태를 다시 확인할 수 있습니다.'),
      ],
      if (_busy) const LinearProgressIndicator(),
      Text(_message),
    ]),
  );
}
