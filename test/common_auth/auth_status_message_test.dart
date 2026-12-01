import 'package:flutter_test/flutter_test.dart';
import 'package:neorang_narang_app/common_auth/auth_status_message.dart';

void main() {
  test('connection failure differs from a response timeout', () {
    expect(authenticationFailureMessage('Login request connection failed'), contains('서버에 연결하지 못했습니다'));
    expect(authenticationFailureMessage('Login request timeout'), contains('응답 시간이 초과'));
  });
  test('HTTP authentication rejection differs from service failure', () {
    expect(authenticationFailureMessage('HTTP rejected (GET session: 401)'), contains('인증이 거부'));
    expect(authenticationFailureMessage('HTTP rejected (POST session-exchange: 503)'), contains('서버가 요청을 처리하지 못했습니다'));
  });
  test('rate limiting and logout rejection have specific guidance', () {
    expect(authenticationFailureMessage('HTTP rejected (POST login-transactions: 429)'), contains('잠시 기다린'));
    expect(authenticationFailureMessage('HTTP rejected (POST logout: 401)', signingOut: true), contains('로그아웃 확인이 거부'));
  });
  test('callback and local session failures are not network errors', () {
    expect(authenticationFailureMessage('Callback validation'), contains('브라우저 인증을 확인하지 못했습니다'));
    expect(authenticationFailureMessage('Stored session read'), contains('저장된 로그인 상태'));
    expect(authenticationFailureMessage('Session storage write'), contains('이 기기에 저장하지 못했습니다'));
  });
  test('unknown stage and embedded sensitive text never enter normal guidance', () {
    const privateStage = 'https://synthetic.invalid/?code=private-marker';
    expect(authenticationFailureMessage(privateStage), isNot(contains('private-marker')));
    expect(authenticationFailureMessage('HTTP rejected (GET $privateStage: 401)'), isNot(contains(privateStage)));
    expect(authenticationFailureMessage(privateStage, signingOut: true), contains('로그아웃을 완료하지 못했습니다'));
  });
}
