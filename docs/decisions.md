# 설계 결정 기록

> 고민한 선택을 "선택 / 이유 / 버린 대안"으로 남깁니다. 면접 답변의 재료입니다.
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
