# SubDay Flutter 구조

> 전체 그림을 설명하는 문서입니다. 계층별 작성법은 `docs/guides/`를 봅니다.

## 1. 실무 프로젝트 두 개에서 가져온 것

### 실무 프로젝트 A: 계층은 나눴지만 반복이 많았음

```
ApiClient → DataSource → Repository → Notifier → View
               │
               └─ 응답 모델이 공통 응답 클래스를 상속하고,
                  생성자 안에서 Map 값을 하나씩 손으로 파싱
```

- ✅ **DataSource 계층:** 통신 코드가 Repository와 분리돼 있음
- ❌ 모델마다 공통 응답 클래스를 상속하고 파싱 코드를 반복해서 작성
- ❌ 모델이 값을 바꿀 수 있음
- ❌ State의 `copyWith`를 손으로 작성
- ❌ Repository가 구체 클래스라 테스트에서 바꿔 끼울 수 없음

### 실무 프로젝트 B: 모델은 좋아졌지만 계층이 얕았음

```
ApiClient → Repository → Notifier → View
               │
               └─ 통신 호출 + fromJson + 예외 처리를 한 곳에서
```

- ✅ **freezed:** `fromJson`, `copyWith`, `==`가 자동 생성되고 모델이 불변
- ❌ DataSource가 없어서 Repository가 통신, 파싱, 예외 처리를 모두 맡음
- ❌ 결과 코드가 들어 있는 서버 응답 모양이 Notifier까지 올라감
- ❌ 필드가 전부 nullable이라 화면마다 `?? ''`
- ❌ State에 `isLoading`과 `errorMessage`가 따로 있어 말이 안 되는 조합이 가능

### SubDay: 두 장점을 합치고 아쉬운 점을 보완

```
          ┌────────────── feature ──────────────┐
          │ Screen ──▶ Notifier ──▶ State(freezed)│
          └──────────────┬──────────────────────┘
                         │ di의 provider로 받음
          ┌──────────────▼────── domain ─────────┐
          │ Repository 인터페이스, 모델(freezed), 계산 │   순수 Dart
          └──────────────▲──────────────────────┘
                         │ implements
          ┌──────────────┴────── data ───────────┐
          │ RepositoryImpl ── mapper ── DTO(freezed+json)
          │      │                               │
          │ LocalDataSource      RemoteDataSource │   ← A의 DataSource
          │   (Drift)              (ApiClient)    │   ← B의 freezed fromJson
          └──────────────────────────────────────┘
```

| 문제 | 해결 |
|---|---|
| 파싱 코드 반복 | DTO는 freezed + json_serializable로 생성 |
| 서버 모양이 화면까지 감 | DTO는 data 안에서만, mapper로 domain 모델로 변환 |
| Repository가 모든 일을 함 | DataSource(가져오기) / Repository(합치기, 변환, 오류) 분리 |
| 테스트 불가 | domain에 인터페이스, 테스트에서 Fake로 교체 |
| 상태 조합 오류 | 조회는 `AsyncValue`, 입력은 동작 플래그 + sealed error |
| 계층 규칙을 사람이 지켜야 함 | `test/architecture_test.dart`가 import 검사 |

## 2. 계층과 의존 방향

| 계층 | 아는 것 | 모르는 것 |
|---|---|---|
| `feature` | domain, di, core(router, designsystem) | data |
| `di` | data, domain, core, notification | feature |
| `notification` | domain, core | feature, data, di |
| `data` | domain, core | feature |
| `domain` | `core/error`만 | Flutter, 통신, DB, 나머지 전부 |

`feature`끼리는 서로 import하지 않습니다. 화면 이동은 `core/router`가 연결합니다.

화살표는 항상 **바깥 → domain** 방향입니다. domain을 바꾸지 않고 DB(Drift → 다른 것)나 API를 바꿀 수 있습니다.

### 폴더 구조

```
lib/
├── main.dart, app.dart   시작점, 테마와 라우터 연결
├── core/                 여러 계층이 함께 쓰는 도구 (network, database, file, error, router, designsystem)
├── domain/               앱 규칙. 순수 Dart (model, billing, reminder, repository 인터페이스)
├── data/                 데이터 출처 (datasource/local, datasource/remote, dto, mapper, repository 구현)
├── di/                   provider 조립 (어떤 인터페이스에 어떤 구현을 넣을지)
├── notification/         알림 예약
└── feature/              화면 단위 기능 (home, edit, settings, stats)
test/                     lib와 같은 구조
```

**한 화면에서만 쓰면 feature, 여러 곳에서 함께 쓰면 core 또는 domain.**

## 3. 안드로이드 버전과 대응

| 안드로이드 (Compose 멀티 모듈) | Flutter (단일 패키지) |
|---|---|
| `core:model` + `core:domain` | `lib/domain/` |
| `core:data` (Room, DataStore) | `lib/data/` + `lib/core/database/` |
| Hilt `DataModule` | `lib/di/` |
| `core:designsystem` | `lib/core/designsystem/` |
| `core:notification` (WorkManager `ReminderWorker`) | `lib/notification/` (`ReminderSync` + 미리 예약, decisions 26) |
| DataStore 설정 | `SettingsRepository` + `SharedPreferencesAsync` |
| `feature:*` (Screen, ViewModel, UiState) | `lib/feature/*` (Screen, Notifier, State) |
| 모듈 경계 = 컴파일 에러 | 폴더 경계 = `architecture_test` 실패 |
| `build-logic` 컨벤션 플러그인 | `analysis_options.yaml` (Flutter는 공통 빌드 설정이 적음) |

## 4. 데이터 흐름 예시: 홈 화면

1. `HomeNotifier.build()`가 `subscriptionRepositoryProvider`에서 Repository를 받음
2. `watchSubscriptions()` → Local DataSource의 Drift `Stream` → mapper → `List<Subscription>`
3. Notifier가 `clockProvider`의 오늘 날짜와 `BillingCalculator`로 정렬·합계 계산 → `HomeState`
4. Screen이 `AsyncValue<HomeState>`를 `switch`로 그림
5. 등록 화면에서 저장하면 Drift 테이블이 바뀌고 → Stream이 새 목록을 보내고 → 홈이 자동으로 다시 그려짐 (두 화면은 서로를 모름)
