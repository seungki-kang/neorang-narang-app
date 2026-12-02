import 'neorang_narang_dev_login.dart';

/// Describe only a completed restore result, never infer why a server rejected it.
String sessionRestoreMessage(SessionRestoreOutcome outcome) => switch (outcome) {
  SessionRestoreOutcome.noSavedSession => '저장된 로그인 정보가 없습니다. 로그인해주세요.',
  SessionRestoreOutcome.expired => '로그인 유효기간이 만료됐습니다. 다시 로그인해주세요.',
  SessionRestoreOutcome.logoutCompleted => '이전 로그아웃 요청을 마쳤습니다. 로그인해주세요.',
  SessionRestoreOutcome.restored => '로그인 상태를 복구했습니다.',
  SessionRestoreOutcome.notAttempted => '로그인이 필요합니다.',
};
