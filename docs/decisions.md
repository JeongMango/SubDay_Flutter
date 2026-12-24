# 설계 결정 기록

> 고민한 선택을 "선택 / 이유 / 버린 대안"으로 남깁니다.
> 새 결정은 아래에 번호를 이어서 추가합니다.

---

## 1. 실무 프로젝트 두 개의 장점을 합친 구조 (2026-12-13)

- **선택:** 실무 프로젝트 A의 DataSource 계층 + 실무 프로젝트 B의 freezed DTO, 그리고 DTO와 domain 모델 분리
- **이유:** A는 계층이 있었지만 파싱 코드가 반복됐고, B는 freezed로 반복이 사라졌지만 Repository 하나가 통신·파싱·예외를 다 맡았음. 둘을 합치면 각자의 약점이 메워짐
- **버린 대안:** 한쪽 구조를 그대로 쓰기
- **관련 문서:** [architecture.md](architecture.md) 1장

## 2. 환율 환산을 첫 출시 버전에 넣음 (2026-12-13)

- **선택:** 안드로이드 기획서에서 2차 기능이던 환율 환산을 MVP로 앞당김. JSON 백업은 출시 후 유지
- **이유:** 안드로이드 버전은 서버 없는 앱이라 통신 계층(Remote DataSource, JSON DTO)을 보여 줄 곳이 없음. 해외 결제 구독(ChatGPT, iCloud 등)은 실제로 필요한 기능이기도 함
- **버린 대안:** 오프라인 앱 그대로 옮기기 (DataSource 분리의 이유가 약해짐)

## 3. 로컬 DB는 Drift (2026-12-13)

- **선택:** Drift (SQLite)
- **이유:** 안드로이드 버전의 Room과 1:1로 비교 가능 (테이블, DAO, Stream, 메모리 DB 테스트). 스키마 버전과 마이그레이션 테스트를 지원. 정렬·필터를 DB에서 처리
- **버린 대안:** Hive (실무 프로젝트에서 사용). 설정이 간단하고 빠르지만 키-값 저장이라 조회·정렬을 Dart에서 해야 하고, 마이그레이션을 직접 챙겨야 함. 원래 `hive` 패키지는 업데이트가 멈춰 커뮤니티 포크(`hive_ce`)로 넘어감
- **비용:** 테이블 정의와 코드 생성, SQL 지식이 필요

## 4. FVM으로 Flutter 3.50.3 고정 (2026-12-13)

- **선택:** 이 프로젝트만 FVM으로 Flutter 3.50.3 사용 (`.fvmrc`). CI도 같은 파일에서 버전을 읽음
- **이유:** 컴퓨터 기본 Flutter(3.35.2)로는 최신 freezed 4, Riverpod 3, build_runner가 설치되지 않음 (Dart 3.10~3.12 요구). 기본 Flutter를 올리면 다른 프로젝트 빌드가 깨질 수 있음
- **버린 대안:** `flutter upgrade` (다른 프로젝트 영향), 옛 버전 고정 (freezed 2·Riverpod 2로 예전 프로젝트와 같아져 개선점을 보여 주기 어려움)

## 5. Material은 `material_ui` 패키지로 import (2026-12-13)

- **선택:** `package:material_ui/material_ui.dart`
- **이유:** Flutter 3.47부터 `package:flutter/material.dart`가 deprecated. Material 라이브러리가 Flutter 본체에서 분리됨
- **참고:** `flutter create` 템플릿은 아직 옛 import를 생성하므로 바로 교체함

## 6. 단일 패키지 + 폴더 계층 + 의존 규칙 테스트 (2026-12-13)

- **선택:** 패키지 하나, `lib/` 아래 폴더로 계층 분리. `test/architecture_test.dart`가 import 문을 읽어 규칙 위반 시 실패
- **이유:** 안드로이드에서는 멀티 모듈로 경계를 컴파일러가 강제했음. Flutter에서 패키지를 나누면 pub workspace, 패키지별 코드 생성 설정 비용이 큼. 테스트로 같은 효과를 CI에서 얻음
- **버린 대안:** pub workspace 멀티 패키지 (규모 대비 설정이 과함), 규칙을 문서로만 두기 (지켜졌는지 확인할 방법이 없음)

## 7. Repository provider는 `lib/di/`에서 조립 (2026-12-13)

- **선택:** provider를 인터페이스 타입으로 `di/`에 선언하고 구현을 넣음. 화면은 `di`만 import
- **이유:** domain에 두면 domain이 구현(data)을 알아야 하고, data에 두면 화면이 data를 import해야 함. 안드로이드 Hilt `DataModule`과 같은 위치. 실무 프로젝트 A는 provider 파일 하나에 모든 provider가 몰려 있어서 core / datasource / repository로 나눔
- **버린 대안:** domain에 `throw UnimplementedError()` provider를 두고 `main`에서 override (domain이 Riverpod을 알게 됨)

## 8. domain은 `core/error`만 import 허용 (2026-12-13)

- **선택:** `Result`, `AppException`은 `core/error`에 두고, domain이 import할 수 있는 core 폴더는 여기 하나뿐. `core/error`도 순수 Dart인지 테스트로 검사
- **이유:** Repository 인터페이스가 `Result`를 돌려줘야 함. 오류 타입은 data와 feature도 함께 쓰므로 core에 둠
- **버린 대안:** `Result`를 domain 안에 두기 (data, feature가 domain/error를 import하는 모양이 어색함)

## 9. 생성 파일(`*.g.dart`, `*.freezed.dart`)은 커밋하지 않음 (2026-12-13)

- **선택:** `.gitignore`에 넣고, CI에서 `build_runner build`로 다시 만듦
- **이유:** 모델 하나를 바꿔도 생성 파일 diff가 커서 리뷰가 어려움. 생성 결과는 소스와 버전으로 항상 재현 가능
- **버린 대안:** 커밋하기 (실무 프로젝트 방식). clone 직후 바로 빌드되는 장점이 있지만, 생성 파일 충돌과 큰 diff가 생김
- **비용:** clone 후 `fvm dart run build_runner build`를 한 번 실행해야 함

## 10. 조회 화면 상태는 `AsyncValue`, 입력 화면은 freezed State (2026-12-13)

- **선택:** 조회 화면은 `StreamNotifier`가 freezed 화면 모델을 내보내고 `AsyncValue`로 로딩·에러를 표현. 입력 화면은 `Notifier` + freezed State(입력값, `isSaving`, sealed error)
- **이유:** `AsyncValue`가 이미 loading / data / error sealed 타입이라 같은 것을 또 만들면 중복. 입력 화면은 "입력 중이면서 저장 중"처럼 동시에 성립하는 값이 있어 union보다 필드가 맞음
- **버린 대안:** 모든 화면에 `HomeState.loading / success / error` sealed union 직접 정의 (AsyncValue와 중복)
- **M3 확정:** 홈은 동작이 없어서 Notifier 없이 `StreamProvider` + `HomeState.from()`(순수 함수). 등록·수정은 `Notifier` + freezed State (decisions 18번)

## 11. 날짜는 직접 만든 `LocalDate`로 계산 (2026-12-14)

- **선택:** `domain/time/local_date.dart`에 년·월·일만 있는 값 타입을 만들고 결제일 계산은 모두 이걸로 함. 내부 계산은 UTC `DateTime`
- **이유:** Dart `DateTime`은 넘치는 날을 다음 달로 넘김 (`DateTime(2026, 2, 31)` = 3월 3일). 1/31 월 결제가 2월에 3/3이 되어 규칙 3~5번이 깨짐. 지역 시간 `DateTime`은 서머타임이 있는 나라에서 하루가 23시간이 되어 날 수 차이가 틀어질 수 있음
- **버린 대안:** `DateTime`을 그대로 쓰고 매번 말일 보정 (보정을 빠뜨리는 곳이 생김), 날짜 패키지 추가 (이 정도 기능에 의존성을 늘릴 이유가 없음)
- **비고:** 계산 메서드와 `Comparable`이 중심인 값 타입이라 freezed 대신 직접 작성. `test/domain/time/local_date_test.dart`에 `DateTime`과의 차이를 테스트로 남김

## 12. 금액은 `Money(최소 단위 int, 통화)` (2026-12-14)

- **선택:** 원은 원 단위, 달러는 센트 단위 `int`로 저장하고 통화와 함께 다님 ($9.99 = `Money(999, usd)`)
- **이유:** 안드로이드 버전은 원화만 있어서 `Long` 원 단위로 충분했음. 환율 환산이 들어오면서 소수점 통화가 필요해짐. `double`은 소수점 오차가 있음
- **버린 대안:** `double` 금액 (오차), `Decimal` 패키지 (최소 단위 정수로 충분)

## 13. 이번 달 지출은 통화별로 계산하고, 원화 합계는 환산기가 따로 냄 (2026-12-14)

- **선택:** `BillingCalculator.spendingInMonth`는 `Map<Currency, int>`를 돌려주고, `CurrencyConverter.sumInKrw`가 환율로 원화 합계를 냄. 환율이 없는 통화는 빼고 `missingRates`에 담음
- **이유:** 결제일 계산과 환율은 바뀌는 이유가 다름 (결제 규칙 vs 서버 데이터). 환율이 없을 때도 결제일 계산은 그대로 동작해야 함
- **버린 대안:** 계산기가 환율을 받아 바로 원화 합계를 냄 (환율 없음 처리가 결제 계산 안으로 섞임)
- **비고:** 환율 자체는 `double`(외화 1단위 = 몇 원)로 두고, 환산 결과만 원 단위로 반올림

## 14. DB에는 날짜를 ISO 문자열, enum을 이름으로 저장 (2026-12-14)

- **선택:** `first_billing_date`는 `'2026-03-15'`, `billing_cycle`은 `'monthly'`, 통화는 `'KRW'`
- **이유:** 날짜를 시각(DateTime)으로 저장하면 시간대가 끼어들어 하루가 밀릴 수 있음. 문자열은 정렬해도 날짜 순서와 같음. enum을 순번으로 저장하면 enum 순서를 바꿀 때 기존 데이터가 다른 값이 됨
- **버린 대안:** Drift `dateTime()` 컬럼 (시각 포함), `intEnum` (순번 저장)
- **비고:** DB 값이 예상과 다르면 mapper가 `ParseException`을 던지고, Repository가 `Failure`나 Stream 에러로 바꿈

## 15. Drift 스키마 파일을 저장소에 커밋 (2026-12-14)

- **선택:** `build.yaml`에 DB를 등록하고 `drift_dev make-migrations`로 `drift_schemas/app_database/drift_schema_v1.json`을 만들어 커밋
- **이유:** 다음에 컬럼을 바꿀 때 "v1에서 v2로 올려도 데이터가 남는지"를 테스트하려면 v1 모양이 필요함. 안드로이드 Room `exportSchema`와 같은 역할 (안드로이드 decisions 20번)
- **버린 대안:** 스키마를 남기지 않고 마이그레이션 코드만 작성 (실제 기기의 옛 DB로만 확인 가능)

## 16. Stream 테스트는 값을 모아서 한 번에 비교 (2026-12-14)

- **선택:** `test/support/stream_recorder.dart`로 Stream 값을 모으고, 동작마다 `pumpEventQueue()`로 기다린 뒤 비교
- **이유:** `emitsInOrder`로 바로 검사했더니, Repository 테스트에서 첫 조회보다 저장이 먼저 끝나 빈 목록을 건너뛰고 실패함. 같은 코드의 DataSource 테스트는 우연히 통과하고 있었음. 실행 순서에 따라 결과가 바뀌는 테스트는 CI에서 가끔 실패해서 신뢰를 잃음
- **버린 대안:** 첫 값을 무시하는 `emitsThrough` (빈 목록 상태를 검사하지 못함), `Future.delayed`로 기다리기 (느리고 여전히 불안정)

## 17. 홈 화면은 Notifier 없이 StreamProvider (2026-12-14)

- **선택:** `homeStateProvider = StreamProvider.autoDispose`, 계산은 `HomeState.from()` 순수 함수
- **이유:** 홈에는 상태를 바꾸는 사용자 동작이 없음 (누르면 다른 화면으로 이동할 뿐). 계산을 순수 함수로 빼면 Riverpod 없이 테스트 가능
- **버린 대안:** `StreamNotifier` (메서드가 없는 빈 클래스가 하나 늘어남)

## 18. 등록·수정은 한 화면, `NotifierProvider.autoDispose.family` (2026-12-14)

- **선택:** 경로 `/edit/0`(새 구독), `/edit/3`(수정). Notifier는 id를 생성자로 받음. 검증은 `EditValidator` 순수 함수
- **이유:** 두 화면의 입력칸이 같음 (안드로이드 decisions 21번). `autoDispose`로 화면을 닫으면 입력 상태가 사라지고, `family`로 구독마다 따로 상태를 가짐. Riverpod 3에서 `FamilyNotifier`가 없어지고 생성자로 인자를 받는 방식으로 바뀜
- **입력값:** 금액은 글자 그대로 State에 두고 저장할 때 숫자로 바꿈. 바꾸다 실패해도 사용자가 친 글자가 사라지지 않음 (안드로이드 decisions 22번)

## 19. Riverpod 3 자동 재시도를 끔 (2026-12-14)

- **선택:** `ProviderScope(retry: noRetry)`
- **이유:** Riverpod 3은 에러가 난 provider를 자동으로 최대 10번 다시 실행함. DB 오류는 다시 해도 대개 같고, 통신 실패는 Repository가 캐시로 대신함. 재시도가 화면 모르게 반복되면 에러 화면이 늦게 뜨고, 위젯 테스트에 타이머가 남음
- **버린 대안:** 기본 재시도 유지 (원인 파악이 어려워짐)

## 20. 경로 문자열(`app_routes.dart`)과 라우터(`app_router.dart`)를 나눔 (2026-12-14)

- **선택:** 화면은 `AppRoutes.edit(id)`만 import
- **이유:** `app_router.dart`는 모든 화면을 import함. 화면이 그 파일을 import하면 순환 참조가 생김

## 21. 환율은 USD 기준으로 받아 교차 계산 (2026-12-14)

- **선택:** `open.er-api.com/v6/latest/USD`를 받고, 원화 환율은 `KRW`, 유로·엔은 `KRW ÷ EUR`처럼 달러를 거쳐 계산
- **이유:** KRW 기준 응답은 `USD: 0.000755`처럼 유효숫자가 3자리뿐이라 뒤집으면 1,324.50원이 됨. USD 기준 응답의 `KRW: 1325.551385`와 1달러에 1원 넘게 차이 남 ($20 구독이면 21원)
- **버린 대안:** KRW 기준을 뒤집어 쓰기 (구현은 단순하지만 오차), API 키가 필요한 유료 API (공개 앱에 키를 넣을 수 없음)
- **조건:** 무료 API 약관에 따라 화면에 출처(Rates By Exchange Rate API)를 표시

## 22. 환율 캐시: 서버의 다음 갱신 시각까지는 통신하지 않음 (2026-12-14)

- **선택:** 응답의 `time_next_update_unix` 전이면 캐시를 그대로 씀. 지났으면 받아 오고, 통신이 실패하면 예전 캐시라도 씀. 캐시는 DTO를 `toJson`으로 저장
- **이유:** 서버가 하루 한 번 갱신하는데 화면을 열 때마다 받으면 낭비. 오프라인에서도 마지막 환율로 합계를 보여 줄 수 있음. 서버 모양(DTO) 그대로 저장하므로 mapper를 바꿔도 캐시를 다시 해석할 수 있음
- **버린 대안:** 고정 시간(예: 6시간) 캐시 (서버 갱신 시각과 어긋남), domain 모델을 저장 (저장용 JSON을 따로 만들어야 함)
- **확인:** 에뮬레이터에서 인터넷을 끄고 앱을 다시 켜도 캐시된 환율로 합계가 표시됨

## 23. 키-값 저장은 `SharedPreferencesAsync` (2026-12-14)

- **선택:** shared_preferences의 `SharedPreferencesAsync`
- **이유:** 안드로이드에서 DataStore를 쓰도록 되어 있음 (안드로이드 버전 decisions 25번과 같은 바탕). 테스트용 메모리 구현(`InMemorySharedPreferencesAsync`)이 공식 제공됨
- **버린 대안:** 예전 `SharedPreferences.getInstance()` (패키지가 새 코드에 권장하지 않음), Drift 테이블 (응답 하나를 담기에는 과함)

## 24. 원화 구독뿐이면 환율을 요청하지 않음 (2026-12-14)

- **선택:** `homeStateProvider`가 외화 구독이 있을 때만 `exchangeRatesProvider`를 watch
- **이유:** 국내 사용자는 대부분 원화 구독만 있음. 필요 없는 통신과 실패 가능성을 없앰. Riverpod은 watch한 provider만 실행하므로 조건부 watch로 간단히 해결
- **테스트:** 앱 흐름 테스트에서 원화 구독만 있을 때 가짜 환율 저장소 호출 횟수가 0인지 확인

## 25. 모르는 예외의 종류는 Repository가 정함 (2026-12-14)

- **선택:** `guard(..., otherwise: ...)`. 구독 저장소는 `database`, 환율 저장소는 `unknown`
- **이유:** 처음에는 공용 함수가 모르는 예외를 전부 `database`로 분류했는데, 환율 쪽에 그대로 쓰면 통신 문제가 "DB 오류"로 보고됨

## 26. 알림은 "매일 깨어나 확인" 대신 "앞으로 3회차를 미리 예약" (2026-12-14)

- **선택:** `ReminderPlanner.plan()`이 구독마다 앞으로 3회차의 알림 시각을 계산하고, `flutter_local_notifications`의 `zonedSchedule`로 OS에 미리 예약. 구독·설정이 바뀌면 `ReminderSync`가 모두 지우고 다시 예약
- **이유:** 안드로이드 버전은 WorkManager로 매일 한 번 깨어나 그날 알릴 구독을 골랐음 (안드로이드 decisions). Flutter에서 같은 방식을 쓰려면 백그라운드에서 Dart를 따로 띄워 DB와 provider를 다시 조립해야 해서 복잡하고, 기기마다 실행이 보장되지 않음. 미리 예약하면 알림 시각에 Dart 코드가 돌 필요가 없음
- **안드로이드에서 버렸던 이유(수정·삭제마다 다시 계산)는 어떻게 해결했나:** 바뀐 것만 고치지 않고 "모두 지우고 다시 예약". 구독 수십 개 × 3회차라 비용이 작고, 지운 구독의 알림이 남는 종류의 버그가 원천적으로 없음. 알림 번호를 `구독 id × 10 + 회차`로 정해 같은 입력이면 같은 결과
- **3회차인 이유:** 앱을 몇 달 열지 않아도 알림이 끊기지 않게. 앱을 열 때마다 다시 채워짐. 안드로이드의 앱당 알람 개수 제한(500)에도 여유
- **버린 대안:** `workmanager` 플러그인으로 매일 실행 (위 이유), 다음 1회차만 예약 (앱을 안 열면 한 번 알리고 끝남)

## 27. 정확한 알람 대신 `inexactAllowWhileIdle` (2026-12-14)

- **선택:** `AndroidScheduleMode.inexactAllowWhileIdle`
- **이유:** 정확한 알람은 Android 12부터 `SCHEDULE_EXACT_ALARM` 특별 권한이 필요하고, 사용자가 설정 화면까지 가서 켜야 함. "내일 결제" 알림은 몇 분 늦어도 문제없음. 에뮬레이터에서 `dumpsys alarm`으로 확인하면 1시간 창(window) 안에 울리도록 등록됨
- **재부팅:** 플러그인의 `ScheduledNotificationBootReceiver`가 부팅 후 예약을 다시 등록 (Manifest에 `RECEIVE_BOOT_COMPLETED`와 receiver 추가)

## 28. 알림 권한은 첫 구독이 생겼을 때 묻기 (2026-12-14)

- **선택:** `ReminderSync`가 예약할 알림이 처음 생긴 순간 한 번만 권한을 요청. 거절했으면 설정 화면에 안내 카드와 "허용" 버튼
- **이유:** 빈 앱을 열자마자 권한을 물으면 왜 필요한지 몰라서 거절하기 쉬움. 구독을 등록한 직후면 이유가 분명함
- **버린 대안:** 앱 시작 때 묻기, 설정 화면에서만 묻기 (사용자가 설정을 안 열면 알림이 안 옴)

## 29. 플러그인 요구에 맞춘 Android 빌드 설정 (2026-12-14)

- **선택:** `compileSdk = maxOf(flutter.compileSdkVersion, 37)`, core library desugaring 켜기 (`desugar_jdk_libs 2.1.4`)
- **이유:** `flutter_local_notifications` 23이 compileSdk 37 이상과 desugaring(`java.time` 사용)을 요구. Flutter 기본값(36)보다 높아서 직접 지정. `maxOf`로 둔 이유는 나중에 Flutter 기본값이 올라가면 그걸 따르게 하려고

## 30. 설정 저장소: 저장 성공 시 값을 직접 흘려보냄 (2026-12-14)

- **선택:** 설정은 DTO를 JSON 한 덩어리로 `SharedPreferencesAsync`에 저장. `SettingsRepositoryImpl`이 저장에 성공하면 broadcast로 새 값을 보내고, `watch`는 "저장 알림을 먼저 구독 → 그다음 읽기"로 읽는 사이의 저장을 놓치지 않음
- **이유:** 키-값 저장소는 Drift와 달리 변경을 알려 주지 않음. 설정 화면과 알림 예약이 같은 값을 지켜봐야 함
- **테스트에서 찾은 버그:** 처음에는 Notifier가 저장만 하고 state는 스트림이 바꾸게 했는데, 연달아 바꾸면(며칠 전 → 시각) 두 번째 저장이 옛 값에서 고쳐 첫 변경이 사라짐. 저장 성공 시 Notifier가 state를 바로 바꾸도록 수정
- **버린 대안:** 항목마다 키 하나 (세 값이 항상 같이 읽히고 바뀌어서 이득이 없음)

## 31. 백업 파일: 별도 DTO + `format_version` + fixture로 모양 고정 (2026-12-14)

- **선택:** `BackupDto`(파일 모양)를 DB 행(`SubscriptionRow`)이나 domain 모델과 따로 둠. 파일 맨 위에 `format_version: 1`. `test/fixtures/backup_v1.json`을 가져오는 테스트로 v1 모양을 고정
- **이유:** 한 번 내보낸 파일은 사용자 손에 남아서, 앱이 업데이트돼도 읽을 수 있어야 함. DB 컬럼이나 domain 필드 이름을 바꿔도 파일 모양은 그대로여야 하므로 DTO를 따로 둠 (M4의 "DTO와 domain 분리"를 같은 이유로 다시 씀). 더 큰 번호(새 앱이 만든 파일)는 읽지 않고 안내
- **id를 넣지 않은 이유:** 다른 기기의 DB id는 의미가 없음. 가져올 때 새로 정함
- **버린 대안:** domain 모델에 `toJson`을 붙여 그대로 저장 (domain 필드를 바꾸면 옛 백업을 못 읽음), DB 파일 통째로 복사 (Drift 스키마 버전과 묶여 버림)

## 32. 가져오기는 "전부 검사 → 한 트랜잭션으로 교체" (2026-12-14)

- **선택:** 파일의 모든 구독을 domain 모델로 바꿔 본 뒤에야 DB를 건드림. `replaceAll`은 Drift `transaction` 안에서 삭제 + `batch` 삽입
- **이유:** 10개 중 9번째가 잘못된 파일이면 8개만 들어가고 기존 목록은 지워진 상태가 가장 나쁨. 검사 단계에서 실패하면 아무것도 안 바뀌고, 쓰다가 실패해도 트랜잭션이 되돌림. 테스트: 모르는 통화가 하나라도 있으면 기존 목록이 그대로인지 확인
- **합치기 대신 교체:** 완료 기준이 "내보낸 파일을 가져오면 똑같이 복원". 합치면 같은 구독이 두 번 생기는 문제를 풀어야 함. 대신 확인 창에서 "지금 목록은 지워져요"를 알림
- **알림 설정은 백업에 넣지 않음:** 알림 시각은 기기와 생활 패턴에 따른 값이라 새 기기에서 다시 고르는 편이 자연스러움. 구독 목록이 바뀌면 `ReminderSync`가 알림을 자동으로 다시 예약 (에뮬레이터에서 3개 가져오기 → 알람 9개, 되돌리기 → 3개 확인)

## 33. 파일 저장·열기는 `file_picker` + 인터페이스 (2026-12-14)

- **선택:** `core/file/text_file_gateway.dart`의 `TextFileGateway` 인터페이스, 구현은 `file_picker`의 `saveFile`/`pickFiles` (안드로이드 시스템 파일 창, SAF)
- **이유:** 사용자가 고른 위치에만 쓰므로 저장소 권한이 필요 없음. 파일 창은 테스트에서 띄울 수 없어서 인터페이스 뒤에 두고 `FakeTextFileGateway`로 바꿈
- **버린 대안:** `share_plus`로 공유 (가져오기는 따로 해결해야 함), 앱 전용 폴더에 저장 (앱을 지우면 같이 지워져 백업 의미가 없음)

## 34. 통계는 "실제 결제 예정"과 "한 달 환산"을 나눠 보여 줌 (2026-12-14)

- **선택:** 막대그래프는 이번 달부터 12개월, 그달에 실제로 결제되는 금액(`spendingInMonth`). 구독별 목록은 한 달 환산 비용(`monthlyEquivalent`)과 비중
- **이유:** 연 결제(예: iCloud 14,300원)는 결제하는 달에만 크게 튀어서 "어느 달에 돈이 많이 나가나"를 보려면 실제 결제 기준이 맞음. 반대로 "어떤 구독이 비싼가"를 비교하려면 주기를 맞춘 한 달 환산이 맞음. 둘 다 M1에서 만든 domain 함수를 그대로 씀 (새 계산 규칙 없음)
- **계산 위치:** 홈처럼 `StatsState.from()` 순수 함수. 숫자를 손으로 계산한 표로 테스트 (연 결제는 해당 달에만, 주 결제는 달마다 4~5회, 환율 없는 구독은 맨 뒤 비율 0)

## 35. 차트는 라이브러리 없이 위젯으로 (2026-12-14)

- **선택:** `Row` + `Container` 막대 12개. 가장 큰 달만 진한 색, 막대마다 `Semantics`로 "3월 31,900원"
- **이유:** 막대 12개는 위젯으로 충분하고, 위젯 테스트에서 `Key('stats_bar_2026-03')`로 바로 찾을 수 있음. 차트 라이브러리는 의존성과 업데이트 부담에 비해 얻는 게 적음
- **버린 대안:** `fl_chart` (축, 터치, 애니메이션이 필요해지면 다시 검토)

## 36. 두 화면이 같이 쓰는 provider는 `di/shared_providers.dart` (2026-12-14)

- **선택:** `subscriptionsProvider`, `exchangeRatesProvider`, `ratesIfNeeded()`를 `feature/home`에서 `di`로 옮김
- **이유:** 통계 화면도 같은 데이터가 필요한데 feature끼리는 import 금지 ("한 화면에서만 쓰면 feature, 여러 곳에서 쓰면 공용"). "외화 구독이 있을 때만 환율 요청"(decisions 24) 규칙도 함께 옮겨서 두 화면이 같은 규칙을 씀

## 37. 알림 아이콘을 앱 아이콘과 분리하고 리소스 축소에서 제외 (2026-12-24)

- **선택:** 앱 아이콘은 안드로이드 버전과 같은 그림, 알림은 단색 `ic_notification`. `res/raw/keep.xml`로 보존
- **이유:** 알림 작은 아이콘은 시스템이 단색으로 칠해서 컬러 앱 아이콘을 쓰면 모양을 알아볼 수 없음. Dart에서 이름으로만 쓰는 리소스라 릴리스 빌드에서 삭제되는 것을 APK에서 확인함
- **버린 대안:** `@mipmap/ic_launcher`를 알림에도 그대로 쓰기
