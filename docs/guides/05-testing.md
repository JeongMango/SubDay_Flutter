# 05. 테스트

> 언제 읽나: 테스트를 쓰거나, 무엇을 테스트할지 정할 때.

## 1. 무엇을 어디서 테스트하나

| 종류 | 대상 | 위치 | 방법 |
|---|---|---|---|
| 규칙 | 계층 의존 규칙 | `test/architecture_test.dart` | import 문 검사 (이미 있음) |
| 단위 | `BillingCalculator`, `ReminderPlanner` | `test/domain/` | 순수 Dart, 오늘 날짜를 파라미터로 |
| 단위 | mapper (DTO → domain) | `test/data/mapper/` | JSON 문자열 → `fromJson` → `toDomain` |
| 단위 | Repository 구현 | `test/data/repository/` | 가짜 DataSource를 넣음 |
| 통합 | Local DataSource + Drift | `test/data/datasource/` | 메모리 DB (`NativeDatabase.memory()`) |
| 단위 | Remote DataSource, ApiClient | `test/core/network/` | 가짜 `HttpClientAdapter` |
| 단위 | Notifier | `test/feature/` | `ProviderContainer.test` + Fake Repository |
| 위젯 | 앱 전체 흐름 (추가 → 홈 → 수정 → 삭제, 알림 설정) | `test/app_test.dart` | 실제 화면·라우터 + Fake Repository + FixedClock |
| 단위 | 알림 예약 동기화, 알림 문구 | `test/notification/` | 가짜 예약기(`FakeNotificationScheduler`)가 "지금 예약된 목록"을 들고 있음 |

- **결제일·금액 계산은 100% 통과가 목표입니다.** 나머지는 주요 시나리오만. 커버리지 숫자에 집착하지 않습니다.
- `test/` 폴더 구조는 `lib/`와 같게 둡니다.

## 2. Fake를 쓰는 이유

Notifier는 Repository **인터페이스**만 압니다. 그래서 테스트에서는 메모리에 저장하는 Fake 구현을 넣습니다.
Mock 라이브러리로 "이 함수가 불렸나"를 확인하기보다, Fake로 "저장했더니 목록에 나오나"를 확인합니다.

```dart
// test/fakes/fake_subscription_repository.dart (여러 테스트가 함께 씀)
class FakeSubscriptionRepository implements SubscriptionRepository {
  final _items = <Subscription>[];
  final _controller = StreamController<List<Subscription>>.broadcast();
  bool failNextSave = false;            // 실패 상황 흉내
  ...
}
```

- Fake는 `test/fakes/`에 한 벌만 둡니다 (`FakeSubscriptionRepository`, `FakeExchangeRateRepository`, `FakeSettingsRepository`, `FakeNotificationScheduler`, `FixedClock`). `failNextWrite`, `failReads`로 실패 상황을 흉내 냅니다. (안드로이드는 모듈마다 복사해야 했지만 Flutter는 한 패키지라 공유 가능)

## 3. Notifier 테스트 공식 (Riverpod 3)

```dart
test('이름이 비어 있으면 저장하지 않고 에러 상태가 된다', () async {
  final repository = FakeSubscriptionRepository();
  final container = ProviderContainer.test(            // 테스트 끝나면 자동 정리
    overrides: [
      subscriptionRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 10))),
    ],
  );

  await container.read(editNotifierProvider.notifier).onSaveTap();

  expect(container.read(editNotifierProvider).error, isA<EmptyNameError>());
  expect(repository.savedCount, 0);
});
```

## 4. Stream 테스트

Drift `watch()` 같은 Stream을 `emitsInOrder`로 바로 검사하면, 첫 조회가 끝나기 전에 저장이 먼저 일어나 첫 값(빈 목록)을 건너뛰는 일이 생깁니다. 실행할 때마다 결과가 달라지는 테스트가 됩니다.

`test/support/stream_recorder.dart`로 값을 모아 두고, 동작할 때마다 `settle()`로 기다린 뒤 한 번에 비교합니다.

```dart
final recorder = StreamRecorder(repository.watchSubscriptions());
await recorder.settle();                 // 첫 값
await repository.saveSubscription(sub);
await recorder.settle();
expect(recorder.values, [[], [sub]]);
```

테스트용 메모리 DB는 `test/support/test_database.dart`의 `openTestDatabase()`를 씁니다.

## 5. 오늘 날짜 고정

- 계산 함수는 `today`를 파라미터로 받으므로 테스트에서 날짜를 직접 넣습니다.
- Notifier는 `clockProvider`를 `FixedClock`으로 override합니다.
- 테스트 안에서 `DateTime.now()`를 쓰지 않습니다. 날짜에 따라 결과가 바뀌는 테스트가 됩니다.

## 6. 테스트 이름

- 한국어로, "상황 → 결과" 형태로 씁니다: `'월 결제, 첫 결제 1/31이면 평년 2월은 2/28'`
- `group`으로 대상을 묶습니다: `group('BillingCalculator.nextBillingDate', ...)`

## 7. 실행

```bash
fvm flutter test                          # 전부
fvm flutter test test/domain              # 폴더만
fvm flutter test --name '말일'             # 이름에 '말일'이 들어간 테스트만
```

생성 파일이 필요한 테스트는 먼저 `fvm dart run build_runner build`를 실행합니다.
