## 2026-12-03 백업 선택·복구 키 보관 안내 후보

기준 앱main de2ac6b/PR14, 사용자 확인 CI49 통과. 이번 변경은 화면 선택/동의 UX와 합성 테스트에 한정한다. 기록0선택은 확인버튼 disabled, 선택개수 표시. 복구키 보관확인 checkbox와 명시적 백업시작을 분리한다. 복사는 명시적 버튼에서만 수행하며 플랫폼 Clipboard 완료/오류를 고정문구로 표시한다. 복사성공만으로 보관확인/동의/업로드를 진행하지 않는다. Clipboard내용 readback/로그/자동복사는 하지 않는다.

새키는 키보관창 종료후 다시표시되지 않고 새백업완료전까지 기존키 보관이 필요함을 안내한다. 손실키는 서버복구불가, 기기에기록이남았다면 새백업+새키로 재보관가능하나 기존서버백업교체/선택기록범위를 먼저 확인하도록 설명한다. 사용자 계정/복구키/기록을 자동이전·변환하지 않는다. restore 입력 helper와 화면제목만 정리하며 기존키검증/초기화/복호화/복원동작은 유지한다.

정적확인: 키보관확인 이후 _backup의 암호화/grant/GET/교체확인/CAS PUT 순서와 _restore/_revoke 함수내용 동일, auth/crypto/vault/SQLite/서버변경 없음. 기존취소/명시적업로드 테스트에 선택/보관게이트 assertion추가. 신규3개는 명시복사성공후취소 무전송/복사실패안내무전송/분실안내무전송. 모든합성데이터이며 실제키/클립보드는 사용하지 않는다. Flutter SDK 부재로 이번수정 test/analyze/build는 NOT_RUN. 과거303PASS를 이번패치PASS로 사용하지 않는다.

다음: 별도feature/nn-backup-guidance에서 source3파일적용→PC전체Flutter검사/분석→빌드→5556에서 선택0/1건, 키보관확인 전후 버튼, 취소/분실안내/기록보존 확인. 실제백업교체는 별도 명시확인 후에만 수행한다. key가보이는스크린샷/로그는 수집하지 않는다. 기존자동생성파일/백업파일은 보존한다.

---

## 2026-12-02 로그인 복구 결과 안내 후보

기준: 앱PR13/main ec189e3 및 CI46 통과. 계정A 기존세션이 로그인필요로 표시되고 수동복구도 같았으나, 새로그인 직후 강제종료/재실행→계정화면에서는 버튼조작 없이 로그인완료를 확인했다. 앞선 세션의 만료/정보부재 원인은 확정하지 않는다. 자동복구가 항상 실패한다는 근거도 없다.

controller.lastRestoreOutcome은 notAttempted/noSavedSession/expired/logoutCompleted/restored 고정값만 공개한다. restore 시작마다 이전값을 비우고 실제 read결과, 만료정보 정리 성공, pending logout처리/정리 성공, 서버검증/세션설정 성공 뒤에만 해당값을 기록한다. 실패는 이전복구성공 결과를 재사용하지 않는다. credential/account/timestamp는 노출하지 않는다. 기존 Future<void> restore와 검증/저장/삭제/로그아웃 순서 및 예외동작 유지. 유효기간 연장/자동재인증/검증우회 없음.

계정UI는 자동복구와 명시적 상태복구 성공시에만 고정결과 안내를 적용한다. 로그인성공/브라우저대기/로그아웃 및 오류안내는 기존경로를 유지한다. 저장정보부재는 로그인안내, 로컬유효기간경과는 만료안내, pending logout완료는 로그아웃완료안내로 구분한다. 401/네트워크/손상값을 세션만료로 추정하지 않는다. 만료값을 한 번 정리한 뒤 다음복구에서 정보부재로 표시될 수 있으며 그 의미는 정확하다.

정적검사: 표시용 enum/field/getter/대입 및 raw-null 분기확장만 제거하면 controller내용이 기준과 같음. vault/crypto/SQLite/backup/revoke/home구현은 바이트동일. 기존persistent회귀에 결과assertion 및 정보없음/실패후과거결과재사용방지2개 추가. 실제계정UI의 자동복구로 정보없음/만료/손상값 구분3개 mock위젯테스트 추가. 기본DEV/PERSIST 플래그 필요. 이번후보 Flutter test/analyze/build는 SDK부재로 NOT_RUN. 실제사용자 저장세션/시간을 조작하는 수동검증은 하지 않는다.

다음: ec189e3에 source6파일만 새 feature/nn-session-recovery-guidance로 적용 → PC full test(DEV/PERSIST/INTEGRATED flags) 및 analyze → APK5556 업데이트 → 새로그인 직후 재실행 자동복구 확인. 없는정보/만료/손상은 합성테스트로 검증하며 실제기록·세션을 지우거나 기기시계를 바꾸지 않는다. 원인수정완료나 운영출시로 주장하지 않는다.

---

## 2026-12-02 내 계정 화면 분리 후보

현재 근거: Flutter PR12/main345303f 및 CI43 통과, 서버 PR34/main4edfa8e 및 CI77 통과. 사용자 PC 전체 서버오프라인443개/415PASS/28SKIP, 통합회귀100개/98PASS/2SKIP 확인. 병합 서버코드의 기존 개발Supabase auth/backup readiness probe PASS. 이는 전체 RLS감사/운영배포 검증이 아니다.

홈 개발계정카드를 제거하고 같은 Android/debug/account 조건의 appbar 내계정 아이콘으로 이동한다. 별도 DevAuthPage(accountMode:true)에서 로그인/상태복구/로그아웃과 기존 백업화면을 제공한다. 계정모드의 내부상태 문자열을 일반 사용자문구로 표시하되 controller 상태전이는 변경하지 않는다. 개발환경/명시적업로드 안내와 플래그 제한을 유지한다. 계정화면은 SafeArea+scroll로 작은화면을 지원하며 홈복귀시 기존 loadProgress로 복원결과를 다시 읽는다.

수명 변화: 계정화면 진입시에만 인증 controller/Android handoff handler를 만들며, 화면종료시 기존 dispose로 해제한다. 백업화면을 push하는 동안에는 계정화면이 유지된다. 재진입은 기존 vault 자동 restore 경로를 따른다. 홈에 별도 로그인세션을 추가 보관하지 않는다. 브라우저 인증을 마치기 전에 계정화면을 닫는 경우에는 기존 cold-start/거래단일사용 보호에 따라 새 로그인 필요. SQLite/기록/암호화/백업/철회 구현/서버/DB/인증 vault키는 변경하지 않는다.

검증: source baseline은 사용자검토 NN-staged-review.patch를550a1f8 snapshot에 적용해 복원한345303f 변경내용. 보호대상 crypto/controller/backup/revoke/SQLite 구현 바이트동일 정적검사 및 패키지SHA 검증. 기존 account widget 기대문구 수정, 작은화면/큰글씨/뒤로가기 및 백업navigation중 세션보존 테스트2개 추가. Flutter SDK 부재로 이번 수정 test/analyze/build 모두 NOT_RUN. 과거PASS를 이번화면PASS로 사용하지 않는다.

다음: 345303f 기반 새 feature/nn-account-screen 브랜치에 source만 적용 → PC full test(DEV/INTEGRATED 플래그)+analyze → build/5556 update → 홈계정카드제거/계정진입/로그인복구/백업왕복/재진입/기록1건 상세 보존 확인. 기존 자동생성파일 및 수정전백업은 보존하고 Git add/commit/push/설치는 자동실행하지 않는다.

---

# 통합판의 공통 계정 새 백업·복원 후보

대상: D:\CHGO-VibeCodeing\NN-Auth-PR11-Review, 기준 550a1f8. 사용자 제공 NN_Integrated_Backup_Source_20261201-174432.zip(HEAD archive)의 lib/test/android 소스 기준이다. 사용자 Git 보고의 플랫폼 자동 생성 7개 파일은 보존한다. 현재 PC를 직접 수정하거나 앱/서버/DB를 실행한 것은 아니다.

## 현재 근거와 완료 조건

사용자 확인: com.jesuslab.neorangnarang에서 완료 기록 1건과 상세 내용이 열린다. com.example.neorang_narang_app의 기록은 0건이며 두 앱은 별도 저장 공간이다. 원래 통합판의 neorang_narang.db 및 journal을 앱 중지 후 tar로 PC에 보존하고 아카이브 파일 readback을 확인했다. 원래 앱에 1건이 유지됨을 다시 확인했다. 이 근거는 tar 복원/SQLite 무결성 검증 완료를 의미하지 않는다.

기존 MySQL 동의 2건은 같은 외부 신원에 대응하지만 common 계정 UUID가 모두 달랐다는 사용자 read-only audit 결과가 있다. 복구 키가 없으므로 이전 서버 암호문을 계정 UUID만 바꿔 복원하지 않는다. 현재 로컬 기록을 사용자가 선택하고 현재 공통 계정으로 새 동의·새 키를 사용해 다시 백업하는 것이 이번 경로다. 이전 계정/백업/동의를 자동 이전하거나 삭제하지 않는다.

## 변경 계약

NN_INTEGRATED_BACKUP=true + 기존 NEORANG_DEV_LOGIN 및 올바른 공개 client 설정이 있는 debug 통합판의 계정 패널에만 버튼을 추가한다. 기본 비활성. 로그인만으로 기록을 읽거나 업로드하지 않는다. 사용자가 백업 화면을 열고 기록을 선택한 뒤 복구 키 보관과 업로드에 동의해야 seal → backup-consent POST → 서버 현재 revision GET → 교체 확인(필요시) → CAS PUT 순서가 진행된다. 키 복사는 명시적 버튼으로만 수행한다. 사용자 취소는 로컬 기록을 변경하지 않는다. 기존 서버 백업이 있을 때 교체 취소는 서버 백업 내용을 바꾸지 않지만 앞서 명시한 동의는 이미 부여됐을 수 있다.

세션 어댑터는 로그인 session 객체를 캡처하고 네트워크 전후 동일 session인지 확인한다. 로그아웃/재로그인/만료 후 이전 화면을 사용할 수 없다. 기존 MobileSync credential이나 consent를 복사하지 않는다. API는 /api/v1/mobile/neorang-narang/backup-consent와 /record-backup이다. generic /api/v1/mobile 경로로 fallback하지 않는다.

복원은 이 화면에서 만든 v2 payload만 지원한다. 같은 계정과 복구 키로 인증 복호화한 다음 기록 형식/중복 ID/참여 방식/서명을 확인하고, 사용자가 복원을 확인해야 SQLite에 기록을 삽입한다. restoreMissing은 기존 ID, 삭제 표식, 복구 대기 기록을 건너뛴다. 기존 기록을 덮어쓰지 않는다. DB 이름/버전/테이블 정의/패키지 ID/manifest/계정 vault는 그대로다. DB migration이나 새 기록 소유권 표시는 추가하지 않는다. 이 장치의 기록을 누가 업로드할지 사용자가 현재 로그인 계정을 확인하고 선택해야 한다.

## 명시적으로 새로 정의한 암호화 형식

기존 통합판에는 record-backup crypto 구현이 없다. 임의로 과거 v1 AAD를 추정하지 않고 별도 v2 형식을 사용한다. 채널 jesuslife/common_record_backup_v2, payload version=2. 32-byte 무작위 복구 키(Base64URL 무패딩43자), AES-256-GCM, 매 seal 호출 무작위12-byte nonce, 128-bit tag. AAD는 UTF-8 `jesuslife/nn/common-backup/v2` + NUL + 정규화된 UUID 문자열이다.

전송 envelope는 Base64URL 무패딩(magic NNB2[4] || nonce[12] || ciphertext+tag)이다. 서버는 계속 envelope 문자열의 ASCII bytes를 bytea에 저장하므로 기존 UUID/bytea 스키마 변경은 없다. 새 v2 형식을 기존 v1 백업으로 오인하거나 변환하지 않는다. v1을 복원하려면 해당 과거 클라이언트/키가 필요하며 이 후보는 지원하지 않는다. 복구 키 분실에 대한 서버 우회 복호화 기능은 없다.

Android crypto는 debug 제한, 형식/길이/UUID/키 검증, 고정 오류 응답, 단일 background executor 사용, 결과만 UI thread로 반환한다. plaintext 780000 bytes 상한, envelope 1048576 문자 상한. 이름/서명/은혜/키/토큰은 로그에 쓰지 않는다. 로그·복구 키 자동 파일 저장·자동 클립보드 복사는 없다. 키와 plaintext의 메모리 사본을 완전히 제거한다고 보장하지는 않는다.

## 검증 상태와 실행 순서

PASS: 패키징 전 원본 대비 변경 경로와 hash 검사. android/app/build.gradle.kts, Android manifests, storage_schema.dart, app_database.dart 및 인증/vault 구현 원본 보존 확인. Python 패키징/manifest 및 파일 readback 검사.

NOT_RUN: Flutter/Dart SDK, javac/Kotlin/Android SDK가 이 실행 환경에 없어 flutter analyze, Flutter unit/widget, APK 빌드, Android AES-GCM integration 검사는 실행하지 못했다. 신규 Android crypto는 아직 기기 검증되지 않았다. mock crypto unit/widget 검사는 실제 암호화 구현의 증거가 아니다. 이전 다른 프로젝트의 Flutter PASS나 서버 native PASS를 이번 통합판 검증으로 확대하지 않는다.

준비한 검사:
- test/common_auth/neorang_cloud_backup_session_test.dart: credential/path, 같은 계정 재로그인과 응답 대기 중 세션 변경 차단.
- test/record_backup_feedback_test.dart: 만료 로그인/복호화 실패 안내.
- test/record_backup_restore_test.dart: 기존 편집/삭제/복구 대기 보존, 중복 복원 skip.
- test/record_backup_selection_test.dart: 선택 취소 무전송, 명시적 키 보관·동의 후 암호문만 전송하고 로컬 기록 유지.
- integration_test/common_backup_crypto_test.dart: 기기에서 v2 암복호화/nonce 차이/다른 계정·키·변조·legacy 형식·크기 거부. 합성 자료만 사용한다. 이 테스트를 기록 1건이 있는 기기에 무심코 설치하지 않는다. 별도 검증 기기와 설치 패키지를 먼저 확인한다.

첫 실행: 소스 적용 → targeted Flutter 검사 → 전체 flutter analyze/test → APK 빌드. 이 패키지에는 adb install, flutter run, DB SQL, 서버 활성화 명령이 없다. SDK 검사가 끝나기 전 기록 기기의 앱을 교체하지 않는다. 이후 새 APK 서명/패키지/백업 복원 경계를 확인하고 승인된 기기 업데이트 검증을 진행한다.

## 아직 남은 서버 경계

현재 common login 전용 서버에는 백업 route가 없다. 별도 기존-layout backup 서버의 Supabase migration/전용 역할/준비 상태는 여전히 미적용·차단 상태다. 기존 계정 UUID 차이와 잃어버린 키를 동의 import로 우회하지 않는다. 새 common UUID에 기존 snapshot/fence가 없는지 read-only로 확인하고, 기존 writer가 중단된 근거와 기존 데이터를 보존하는 dev 계획을 검토한 뒤 별도 활성화해야 한다. 이번 소스만 적용해서 서버 백업 성공이 된다고 주장하지 않는다. 운영 배포/외부 서비스 쓰기/기존 백업 교체/실제 계정 도입은 수행하지 않았다.


## 2026-12-01 선택 화면 테스트 대기 수정

사용자 PC 보고: 통합판 flutter analyze No issues found. 최초 targeted 8개 중 6개 PASS, record_backup_selection_test.dart의 2개는 pumpAndSettle timed out. 업로드 NN_Backup_Selection_Test.txt에서 실패 지점은 선택 대화상자를 기다리는 각 pumpAndSettle임을 확인했다.

_busy 상태의 indeterminate LinearProgressIndicator가 대화상자 응답 대기 중 계속 프레임을 예약하므로 전체 화면 settle은 적절한 조건이 아니다. 선택 widget 테스트의 실제 SQLite FFI 입출력도 제거하고 Fake CompletionStore의 즉시 메모리 읽기로 분리했다. SQLite의 편집/삭제/복구 대기/중복 복원 규칙은 별도 record_backup_restore_test.dart에서 계속 검사한다.

수정은 테스트 및 이 인계 문서뿐이다. pumpAndSettle 대신 최대40회 bounded pump로 실제 대화상자/성공 문구/진행 표시 제거 조건을 확인한다. 기존 취소 무전송 및 선택 payload 암호화/명시 동의/GET-then-PUT/로컬 기록 보존 assertion을 유지했다. timeout 값을 늘려서 테스트를 숨기지 않았다.

NOT_RUN: 이 환경에 Flutter SDK가 없어 수정된 테스트의 실제 통과 여부는 아직 확인하지 못했다. PC에서 selection test를 먼저 실행한 뒤 4개 targeted 파일 및 analyze를 재확인해야 한다. 앱·네이티브 crypto·서버·DB·실제 사용자 기록은 변경하지 않았다. 이전6PASS를 수정본 전체 PASS로 확대하지 않는다.


## 2026-12-01 5554 로그인 실패 단계 표시

사용자 PC 보고: related Flutter8개 PASS/analyze PASS/APK 빌드 PASS, 5556 Android crypto3개 PASS. 5556에서 진단 타깃 로그인 및 저장 세션 복구 후 일반 홈으로 돌아와 로그인 유지/백업 버튼 활성화를 확인했다. 5554에서는 APK 서명이 기존 앱과 일치함을 확인 후 install -r, 기록1건/상세 보존 확인. PC DB tar 안전 복사본도 앞서 readback을 확인했으나 복원 무결성 완료는 아니다.

개발 Supabase에 additive 객체 생성, 관리형 postgres의 잠금 역할 전환 순서 수정, dedicated runtime 직접 접속 및 rollback-only RLS/열 권한 검사 PASS. 기존 MySQL 중지/3307 미사용 확인. 신규 common UUID에 기존 snapshot/fence0건인 경로를 위해 준비 값2개를 활성화했고 기존 계정 도입은 하지 않았다. existing_backup probe/serve 준비 PASS, 무인증 backup route401 확인. 이것은 실제 기록 업로드 PASS가 아니다.

현재 차단: 5554에서 경쟁 com.example 패키지를 disable-user 했지만 로그인 실패/시간초과가 지속됨. foreground 통합판 확인, ANR 필터 조회에는 일치 행이 없었으므로 ANR 원인은 미확정. 5556의 정상 로그인과 달리 저장된 세션/핸드오프/네트워크 중 어느 단계인지 아직 근거 부족. 세션 삭제/검증 완화/로그아웃 의도 우회로 해결하지 않는다.

진단 패치는 홈의 실패 문구에 이미 사용 중인 고정 stage만 덧붙인다. 저장 세션 read/decode/expiry cleanup/pending logout/validation 및 session storage write의 고정 단계 표시만 추가한다. 상태 전이·비밀번호·토큰·API body·URI 처리·기록 저장은 바꾸지 않는다. onStage가 출력하는 production 문자열은 호출 단계와 고정 HTTP method/path/status뿐이며 credential/subject/callback URL을 포함하지 않는다.

이 환경은 Flutter SDK가 없어 수정본의 Flutter 실행 NOT_RUN. Run-Diagnostics.ps1은 PC에서 기존 auth 회귀 검사/분석/일반 APK 빌드가 모두 통과해야 5554에 update 설치한다. target AVD/패키지를 검사하고 -r만 사용하며 실패 시 uninstall/초기화 fallback이 없다. 5554 로그인 재시도 뒤 고정 단계만 받아 실제 원인에 근거한 수정을 한다. 서버/DB/기록/네이티브 crypto/manifest/패키지 ID 변경 없음.


## 2026-12-01 개발 백업·복원 확인 및 로그인 UI 후속

사용자 PC 수동 확인: 원본 5554에서 선택 기록 백업 성공, 5556에서 같은 공통 계정으로 1건 복원/0건 건너뜀, 기록 목록 1건과 상세 정상 열림. 같은 백업 재복원은 0건 복원/1건 건너뜀. 개발 환경의 해당 경로 확인이며 전체 운영 배포·네트워크 안정성 보장은 아니다. 간헐적 Login request connection failed는 이후 정상 로그인으로 회복했으나 근본 원인은 미확정이다.

후속 UI 패치: 로그인 상태에서 로그인 버튼 비활성화/로그인 완료 표시, 오래된 클릭 핸들러와 로그인 완료 후 중복 콜백 무시, 브라우저 대기와 명시적 재시작 안내, 고정 실패 단계에 따른 일반 사용자 안내. 기본 계정 화면은 raw stage를 숨기며 NN_AUTH_DIAGNOSTICS 명시 시 표시한다. 로그아웃 재시도 버튼은 유지한다. controller는 비밀을 노출하지 않는 awaitingCallback boolean getter만 추가하며 기존 상태 전이/저장/로그아웃 의도를 보존한다.

정적 검증: getter 제거 시 controller 내용이 기준과 같음, 변경 파일 외 모든 원본 바이트 동일, ZIP 파일/manifest SHA256 일치 확인. 신규 실패 문구 테스트 5개와 상태 UI/controller 테스트 4개, 기존 account_panel 테스트 보강을 포함한다. Flutter SDK 부재로 이번 UI 수정본의 flutter test/analyze/build는 NOT_RUN이다. 앞서 사용자 PC에서 통과한 백업/암호화 검증을 이번 UI 패치 실행 결과로 재사용하지 않는다.

다음: SHA256 사전검사로 소스만 적용 → fake auth 플래그 포함 common_auth 테스트 및 analyze → 모두 통과하면 5556 업데이트 설치 및 로그인/대기/로그아웃/기록1건/중복복원 재확인. DB/서버/암호화/envelope/SQLite/앱 ID는 변경하지 않는다. 기준은 550a1f8 통합판에 이전 통합백업·선택테스트수정·로그인진단 패치 적용본이다. 사용자 변경 충돌 시 덮어쓰지 않고 중단한다.


## 2026-12-01 UI 적용 검증 및 서버 백업 철회 연결

사용자 PC: 로그인 UI 후속 common_auth 테스트39개 PASS, analyze No issues, APK build 및 5556 update PASS. 로그아웃 후 기록1건/상세 보존, 재로그인 및 강제종료/재실행 후 로그인 유지 확인. B계정 복원은 접근 거부, A계정 재로그인 후 0건 복원/1건 건너뜀. 잘못된 키는 복호화 거부 및 기존 상세 보존. 5556 reverse8000 해제 시 통신 실패 안내, 재연결 후 재인증이 필요했고 로그인 복구 후 0건/1건 확인. 세션 만료/401의 구체 원인은 미확정. 이 증거는 특정 개발 시나리오이며 전체 격리 감사·운영 출시 판정이 아니다.

공통 계정 백업 화면에는 기존 legacy MobileSync 철회 버튼이 연결돼 있지 않아 optional RecordBackupRevocation capability로 별도 연결한다. GET backup-consent로 generation을 읽고 서버 백업 삭제/기기 기록 보존 확인창을 띄운다. 취소/계정 전환 시 DELETE를 보내지 않는다. DELETE backup-consent는 확인한 generation만 전달하며 새 generation으로 자동 재시도하지 않는다. inactive 및 같은 generation 응답, 후속 GET의 같은 상태를 확인한 뒤에만 완료 표시한다. 실패는 완료로 표시하지 않으며 같은 버튼에서 다시 상태 조회/명시 확인할 수 있다. 오프라인 자동 삭제 예약 기능은 제공하지 않는다. 앱 종료 후에도 반드시 사용자가 다시 확인해야 한다.

기기 SQLite/기존 _backup/_restore 구현/crypto/인증/서버/DB 스키마 변경 없음. 서버 삭제는 현재 공통 계정의 해당 generation 이하 snapshot 삭제 및 fence 적용이라는 기존 서버 계약을 사용하며 PostgreSQL 운영 백업까지 물리 삭제했다는 의미가 아니다. legacy 계정 사본이나 다른 앱 데이터는 대상으로 삼지 않는다. 기존 API generation-revoke 구현을 사용하는 개발 프로필 전제다.

정적 확인: 기존 backup/restore 함수 바이트 동일, controller/crypto/SQLite 등 변경 대상 외 파일 동일, ZIP SHA256 검사. 신규 adapter6개/UI4개 테스트 포함. 이번 철회 패치 Flutter test/analyze/build 및 실제 계정 삭제는 NOT_RUN. 다음은 소스 적용 → auth 및 backup 관련 테스트/analyze → 5556 update → A 서버 백업 실제 철회/기기1건 보존/이전키 복원차단 → 필요 시 명시적 새 백업과 새 키 보관 확인. 원본5554 및 LD5558 미변경. Git 사용자 작업 보존 및 SHA256 충돌 시 중단.

## 2026-12-01 최종 개발 기기 검증

기준: fix/nn-auth-main-integration, 550a1f8.
근거: 사용자 PC 명령 출력 및 5556 Medium_Phone 수동 확인.

- 관련 Flutter 테스트 54개 PASS, flutter analyze No issues, debug APK build 및 5556 update 설치 PASS.
- 로그인 완료 버튼 비활성화, 로그아웃 후 로컬 기록/상세 보존, 재로그인 및 앱 강제종료 후 세션 복구 확인.
- B계정 백업 접근 거부, A계정 재접속 후 중복 복원 0건/건너뜀1건 확인.
- 잘못된 키 복호화 거부 후 로컬 기록1건/상세 보존 확인.
- ADB reverse 연결 해제 시 통신실패 안내, 재연결 및 재인증 후 중복 복원 확인. 재인증 필요 원인은 미확정.
- 서버 백업 철회 확인창 취소 후 정상 복귀 확인.
- 실제 철회 후 서버 API 완료 응답 및 기존 키 복원 접근 거부 확인. 로컬 기록1건/상세 보존.
- 철회 후 새 키 보관과 명시적 동의로 새 백업 생성 성공. 새 키 복원은 0건/건너뜀1건 확인.
- 개발 시나리오 확인이며 운영 배포, 전체 RLS 감사, 인프라 백업 물리삭제 검증을 의미하지 않음.
- 철회 UI 타입 지정 오류 수정 후 analyze 통과. 확인창 뒤 진행 표시로 인한 테스트 대기 오류 수정 후 관련54개 통과.
- 자동 생성 파일과 수정 전 백업 파일은 이번 변경 대상에서 제외하고 보존.

## 2026-12-02 내 계정 화면 PC 검증 결과

사용자 PC 출력: 전체 Flutter 테스트298개 PASS, analyze No issues, debug APK build 및5556 update 설치 성공.
기기 수동 확인: 홈 개발계정카드 제거/계정아이콘 표시, 진행도1/50 유지, 별도 내계정 화면 진입 정상.
첫 진입에서 로그인 필요로 표시됐으며 원인은 미확정. 수동 상태복구 후 로그인 완료, 홈 복귀/계정 재진입 및 백업화면 왕복 후 로그인 완료 유지 확인.
기존 기록1건과 상세 정상 열림 확인. 이번 화면 변경 검증에서 추가 백업/삭제는 실행하지 않음.
앞선 NOT_RUN은 제작환경 당시 기록이며 이번 PC 실행 결과로 갱신한다. 운영 출시·전체 RLS 감사 판정은 아님.

## 로그인 복구 안내 PC·기기 검증 결과

사용자 PC 출력: 전체 Flutter 테스트303개 PASS, analyze No issues, debug APK build 및5556 update 설치 성공.
최초 새 위젯테스트3개는 전역 플랫폼 설정이 종료 검사 시점까지 남아 실패했다. TargetPlatformVariant로 교체하고 불필요 import 제거 후 개별3개/전체303개/분석 통과.
기기 수동 확인: 자동복구에서 저장세션 유효기간 만료 안내 표시. 계정A 새 로그인 후 강제종료/재실행→계정 진입에서 버튼 조작 없이 로그인완료 및 백업버튼 활성화 확인.
홈 진행도1/50 유지, 기록1건과 상세 보존 확인. 실제자료 삭제나 기기시계 변경으로 만료 상태를 만들지 않았다.
이번 기기의 만료 상태는 확인됐으나 이전 모든 로그인필요 표시의 원인까지 소급 확정하지 않는다.
앞선 NOT_RUN은 제작환경 당시 기록이며 이번 PC 실행 결과와 구분한다. 운영출시·전체 RLS 감사 판정은 아님.

## 2026-12-03 백업 안내 PC·기기 검증 결과

사용자 PC 출력: 전체 Flutter 테스트306개 PASS, analyze No issues, debug APK build 및5556 update 설치 성공.
처음에는 이전 APK 화면이 표시됐으나 최신 APK 재설치 후 선택건수와 버튼 상태를 확인했다.
기기 확인: 0건 선택 시 선택확인 비활성화. 기록 선택 후 키보관창 진입 정상.
복사만 했을 때 보관체크는 비어 있고 백업시작은 회색. 보관체크 후 보라색 활성화 확인.
앞선 복사만으로 활성화됐다는 보고는 재확인에서 재현되지 않았다.
취소 후 정상 복귀, 복구키 분실 안내 펼침, 기존 기록1건과 상세 보존 확인.
이번 수동 검증에서는 새 백업 시작·서버 백업 교체·삭제를 실행하지 않았다. 취소한 시도의 새 키는 기존 서버 백업의 복구 키가 아니다.
제작환경의 NOT_RUN과 이번 PC 검증을 구분한다. 운영 출시·전체 보안 감사 판정은 아님.
