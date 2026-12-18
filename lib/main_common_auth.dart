import 'package:flutter/material.dart';
import 'common_auth/auth_session_store.dart';
import 'common_auth/auth_status_message.dart';
import 'common_auth/session_restore_message.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

import 'common_auth/neorang_narang_dev_login.dart';
import 'common_auth/neorang_narang_one_api_auth_client.dart';

// Explicit debug authentication target. No learning records, sync queues or DB access.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: DevAuthPage()));
}

class DevAuthPage extends StatefulWidget {
  static const publicClientId = String.fromEnvironment(
    'NEORANG_AUTH0_CLIENT_ID',
  );
  static bool get configurationValid => (publicClientId.isNotEmpty &&
      publicClientId.trim() == publicClientId &&
      !RegExp(r'\s').hasMatch(publicClientId));
  static String get configuredClientId => publicClientId;

  const DevAuthPage({super.key, this.embedded = false, this.accountMode = false, this.client, this.backupBuilder});

  final bool embedded;
  final bool accountMode;
  final NeorangAuthClient? client;
  final Widget Function(NeorangDevLogin)? backupBuilder;

  @override
  State<DevAuthPage> createState() => _DevAuthPageState();
}

class _DevAuthPageState extends State<DevAuthPage> {
  static const channel = MethodChannel('jesuslife/mobile_browser');
  static const _callbackChannel = MethodChannel(
    'jesuslife/neorang_common_auth_callback',
  );
  NeorangDevLogin? login;
  String status = 'One API 개발 로그인 · 로그인 필요';
  bool busy = false;
  String stage = 'Ready';

  void showStage(String value) {
    if (mounted) setState(() => stage = value);
  }

  @override
  void initState() {
    super.initState();
    if (!NeorangDevLogin.enabled || !DevAuthPage.configurationValid) return;
    _callbackChannel.setMethodCallHandler((call) async {
      if (call.method == 'returnUri') {
        // A late/duplicate handoff must not turn a valid session into an error.
        if (login?.signedIn == true) return;
        await perform(() async {
          // A fresh controller has no transaction, so cold-start callbacks fail.
          await login!.handleCallback(Uri.parse(call.arguments as String));
        });
      }
    });
    login = NeorangDevLogin(
      store: AndroidAuthSessionStore.enabled && widget.client == null
          ? AndroidAuthSessionStore('neorang:${DevAuthPage.configuredClientId}:loopback8000:v1')
          : null,
      client: widget.client ??
          NeorangOneApiAuthClient(
            transport: NeorangIoAuthTransport(),
            clientId: DevAuthPage.configuredClientId,
            onStage: showStage,
          ),
      onStage: showStage,
      openBrowser: (uri) =>
          channel.invokeMethod<void>('openCommonAuth', '$uri'),
      createPkce: () => pendingPkce!,
    );
    if (login!.store != null) {
      perform(() => login!.restore(), restoring: true);
    }
    channel
        .invokeMethod<void>('ready')
        .timeout(const Duration(seconds: 5))
        .catchError((Object _) {
      if (mounted) setState(() => status = 'Android debug 연결 필요');
    });
  }

  ({String verifier, String challenge})? pendingPkce;

  Future<void> perform(
    Future<void> Function() action, {bool signingOut = false, bool restoring = false}
  ) async {
    if (busy) return;
    setState(() {
      busy = true;
      status = '처리 중';
      stage = signingOut ? 'Logout preparation' : 'Ready';
    });
    try {
      await action();
      if (mounted) {
        setState(
          () => status =
              login!.signedIn
                  ? '개발 로그인 성공 · 업로드 없음'
                  : signingOut
                      ? '로그아웃했습니다.'
                      : login!.awaitingCallback
                          ? '브라우저에서 인증을 마친 뒤 앱으로 돌아오세요.'
                          : restoring
                              ? sessionRestoreMessage(login!.lastRestoreOutcome)
                              : '로그인이 필요합니다.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => status = authenticationFailureMessage(stage, signingOut: signingOut));
      }
    } finally {
      pendingPkce = null;
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    _callbackChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = login?.signedIn == true;
    final awaitingCallback = login?.awaitingCallback == true;
    final displayStatus = !signedIn && status == '개발 로그인 성공 · 업로드 없음'
        ? '로그인이 만료됐습니다. 다시 로그인하세요.'
        : status;
    final accountStatus = displayStatus == '개발 로그인 성공 · 업로드 없음'
        ? '로그인되어 있습니다. 기록은 자동으로 업로드되지 않습니다.'
        : displayStatus == 'One API 개발 로그인 · 로그인 필요'
            ? '백업과 복원에 사용할 계정으로 로그인하세요.'
            : displayStatus;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.accountMode) ...[
          Text('로그인 및 백업', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('로그인 없이 문답을 작성할 수 있습니다. 로그인만으로 기록이 업로드되지 않습니다.'),
          const SizedBox(height: 8),
          const Text('현재 계정 연결과 백업은 개발 환경에서 시험 중입니다.'),
          const SizedBox(height: 16),
        ],
        Text(
          !NeorangDevLogin.enabled
              ? (widget.accountMode ? '이 빌드에서는 계정 연결을 사용할 수 없습니다.' : '개발 로그인 비활성화')
              : !DevAuthPage.configurationValid
                  ? (widget.accountMode ? '계정 연결 설정을 확인해주세요.' : '너랑나랑 공개 Client ID 설정 필요')
                  : widget.accountMode ? accountStatus : displayStatus,
        ),
        if (NeorangDevLogin.enabled && (!widget.accountMode ||
            const bool.fromEnvironment('NN_AUTH_DIAGNOSTICS')))
          Text('현재 단계: $stage'),
        if (login?.store != null)
          TextButton(
            onPressed: busy || awaitingCallback ? null : () => perform(() => login!.restore(), restoring: true),
            child: const Text('로그인 상태 복구'),
          ),
        ElevatedButton(
          onPressed: !NeorangDevLogin.enabled ||
                  !DevAuthPage.configurationValid ||
                  busy || signedIn
              ? null
              : () async {
                  // Also guard an old callback captured before a rebuild.
                  if (busy || login?.signedIn == true) return;
                  await perform(() async {
                    showStage('PKCE generation');
                    final random = Random.secure();
                    String encode(List<int> bytes) =>
                        base64Url.encode(bytes).replaceAll('=', '');
                    final verifier =
                        encode(List.generate(32, (_) => random.nextInt(256)));
                    pendingPkce = (
                      verifier: verifier,
                      challenge:
                          encode(sha256.convert(ascii.encode(verifier)).bytes),
                    );
                    await login!.login();
                  });
                },
          child: Text(
            signedIn
                ? '로그인 완료'
                : awaitingCallback
                    ? '로그인 다시 시작'
                    : widget.accountMode ? '로그인' : widget.embedded ? 'Test Login' : '개발 로그인',
          ),
        ),
        if (widget.backupBuilder != null &&
            const bool.fromEnvironment('NN_INTEGRATED_BACKUP') &&
            NeorangDevLogin.enabled)
          OutlinedButton(
            onPressed: busy || login?.signedIn != true ? null : () async {
              await Navigator.push<void>(context, MaterialPageRoute<void>(
                builder: (_) => widget.backupBuilder!(login!),
              ));
              if (mounted) setState(() {});
            },
            child: Text(widget.accountMode ? '내 기록 백업 및 복원' : '내 기록 새 백업 및 복원'),
          ),
        TextButton(
          onPressed: !NeorangDevLogin.enabled ||
                  !DevAuthPage.configurationValid ||
                  busy
              ? null
              : () => perform(login!.logout, signingOut: true),
          child: Text(widget.accountMode ? '로그아웃' : widget.embedded ? 'Logout' : '로그아웃'),
        ),
      ],
    );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.accountMode ? '내 계정' : '너랑나랑 · 개발 인증',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: content,
        ),
      ),
    );
  }
}
