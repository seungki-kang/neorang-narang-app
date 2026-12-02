/// User guidance derived only from fixed local stages; never echo an exception,
/// response body, credential, callback URL, account ID or unknown stage.
String authenticationFailureMessage(String stage, {bool signingOut = false}) {
  switch (stage) {
    case 'Login request connection failed':
      return '서버에 연결하지 못했습니다. 서버와 기기 연결을 확인한 뒤 로그인 상태 복구를 눌러주세요.';
    case 'Login request timeout':
      return '서버 응답 시간이 초과됐습니다. 잠시 후 다시 시도하세요.';
    case 'Login request transport failed':
      return '서버 통신을 완료하지 못했습니다. 연결 설정을 확인해주세요.';
    case 'Browser launch':
      return '로그인 화면을 열지 못했습니다. 브라우저를 확인한 뒤 다시 시도하세요.';
    case 'Callback validation':
      return '브라우저 인증을 확인하지 못했습니다. 로그인을 다시 시작하세요.';
    case 'Response format validation':
    case 'Authorization URL validation':
      return '로그인 응답을 확인하지 못했습니다. 잠시 후 다시 시도하세요.';
    case 'Stored session read':
    case 'Stored session decode':
    case 'Stored session expiry cleanup':
      return '저장된 로그인 상태를 불러오지 못했습니다. 로그인 상태 복구를 다시 시도하세요.';
    case 'Session storage write':
      return '로그인 상태를 이 기기에 저장하지 못했습니다. 다시 시도하세요.';
    case 'Pending logout revoke':
    case 'Pending logout cleanup':
    case 'Logout preparation':
      return '로그아웃을 마무리하지 못했습니다. 서버 연결을 확인한 뒤 로그인 상태 복구를 눌러주세요.';
  }
  final rejection = RegExp(
    r'^HTTP rejected \((GET|POST) (login-transactions|session-exchange|session|logout): ([1-5][0-9]{2})\)$',
  ).firstMatch(stage);
  if (rejection != null) {
    final status = int.parse(rejection.group(3)!);
    if (status == 429) return '요청이 많습니다. 잠시 기다린 뒤 다시 시도하세요.';
    if (status >= 500) return '서버가 요청을 처리하지 못했습니다. 잠시 후 다시 시도하세요.';
    if (status == 401 || status == 403) {
      return signingOut
          ? '로그아웃 확인이 거부됐습니다. 계정 연결을 확인해주세요.'
          : '인증이 거부됐습니다. 계정과 로그인 설정을 확인해주세요.';
    }
    return '로그인 요청을 확인하지 못했습니다. 계정 설정을 확인해주세요.';
  }
  return signingOut
      ? '로그아웃을 완료하지 못했습니다. 로그인 상태 복구로 다시 확인해주세요.'
      : '로그인을 완료하지 못했습니다. 로그인 상태를 확인한 뒤 다시 시도하세요.';
}
