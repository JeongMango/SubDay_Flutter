# 03. 도메인 (domain/)

> 언제 읽나: 데이터 모양(모델), 결제일·금액 계산, Repository 인터페이스를 만들거나 바꿀 때.

## 1. 한 줄 요약

**domain은 "이 앱이 무엇인가"만 압니다.** 화면, 통신, DB를 모르는 순수 Dart라서 앱을 실행하지 않고 테스트할 수 있습니다.
`test/architecture_test.dart`가 domain의 import를 검사합니다.

## 2. 폴더

| 폴더 | 담는 것 | 예시 |
|---|---|---|
| `domain/time/` | 날짜·시각 값, 지금 시각 약속 | `LocalDate`, `YearMonth`, `LocalTime`, `Clock` |
| `domain/model/` | 앱 전체가 주고받는 데이터 모양 | `Subscription`, `BillingCycle`, `Money`, `Currency`, `NotificationSettings`, `ExchangeRates` |
| `domain/billing/` | 결제일, 월 환산, 월 지출, 원화 환산 | `BillingCalculator`, `CurrencyConverter` |
| `domain/reminder/` | 언제 누구에게 알릴지 계산 | `ReminderPlanner` |
| `domain/repository/` | 데이터 약속 (인터페이스만) | `SubscriptionRepository`, `SettingsRepository`, `ExchangeRateRepository` |

## 3. 모델은 freezed (json 없음)

```dart
// domain/model/subscription.dart
@freezed
abstract class Subscription with _$Subscription {
  const factory Subscription({
    required int id,
    required String name,
    required Money price,
    required BillingCycle billingCycle,
    required LocalDate firstBillingDate,
    LocalDate? freeTrialEndDate,
    @Default('') String memo,
  }) = _Subscription;
}
```

- **domain 모델에는 `fromJson`을 만들지 않습니다.** JSON은 출처의 모양이라 DTO(data/dto)가 맡습니다. 서버 필드 이름이 바뀌어도 domain과 화면은 그대로입니다.
- freezed가 `copyWith`, `==`, `hashCode`, `toString`을 만들어 줍니다. `copyWith`를 손으로 쓰지 않습니다.
- 메서드나 getter를 넣을 때는 `const Subscription._();`를 추가합니다 (freezed 규칙).
- 상태가 여러 갈래인 모델은 `sealed class` + 이름 붙은 생성자로 만들고, 쓰는 쪽은 `switch`로 나눕니다. (freezed 4에는 `.when`, `.map`이 없음)

```dart
final label = switch (cycle) {
  BillingCycle.weekly => '매주',
  BillingCycle.monthly => '매달',
  BillingCycle.yearly => '매년',
};
```

## 4. 금액과 날짜 규칙

- **금액은 `int` 최소 단위**(원, 센트)로 둡니다. `double`은 소수점 오차가 납니다. 통화는 `Money(amountMinor, currency)`로 함께 다닙니다.
- 원화 환산 반올림 규칙은 `BillingCalculator`에서만 정하고 `decisions.md`에 기록합니다.
- **오늘 날짜는 파라미터로 받습니다.** `BillingCalculator.nextBillingDate(sub, today: ...)`처럼 부르고, 안에서 `DateTime.now()`를 부르지 않습니다. 화면 쪽은 `clockProvider`에서 오늘을 받아 넘깁니다.
- **결제일은 `DateTime`이 아니라 `LocalDate`로 다룹니다.** `DateTime(2026, 2, 31)`은 3월 3일로 넘어가서 말일 결제가 틀어지고, 시간대·서머타임이 섞이기 때문입니다. `LocalDate.plusMonths`는 넘치는 날을 말일로 맞춥니다.
- 서로 다른 통화는 그냥 더하지 않습니다. `BillingCalculator.spendingInMonth`는 통화별 합계를 돌려주고, 원화 합계는 `CurrencyConverter.sumInKrw`가 환율로 바꿔서 냅니다. 환율이 없는 통화는 합계에서 빼고 `missingRates`로 알립니다.
- 값 객체(`LocalDate`, `LocalTime`)처럼 계산 메서드와 비교(`Comparable`)가 중심인 작은 타입은 freezed 대신 직접 씁니다. 데이터를 담는 모델은 freezed를 씁니다.

## 5. 계산 로직

- `BillingCalculator`, `ReminderPlanner`는 상태 없는 순수 함수 모음입니다 (`abstract final class` + `static`).
- **결제일·금액 계산은 테스트를 먼저 또는 함께 씁니다.** 테스트 목록은 [docs/plan.md](../plan.md) 5장 표이고, 안드로이드 버전 테스트(`BillingCalculatorTest.kt`)와 같은 상황을 모두 옮깁니다.

## 6. Repository 인터페이스

```dart
// domain/repository/subscription_repository.dart
abstract interface class SubscriptionRepository {
  Stream<List<Subscription>> watchSubscriptions();   // 계속 관찰 → Stream
  Future<Result<Subscription?>> getSubscription(int id);
  Future<Result<int>> saveSubscription(Subscription subscription);
  Future<Result<void>> deleteSubscription(int id);
}
```

- 인터페이스는 domain 모델만 주고받습니다. DTO, Drift row, `Response`가 보이면 안 됩니다.
- `Result`와 `AppException`은 `core/error`에 있습니다. `core/error`는 순수 Dart라서 domain이 import할 수 있는 **유일한 core 폴더**입니다. (`architecture_test`가 `core/error`도 순수 Dart인지 검사)
- UseCase 계층은 만들지 않습니다 (안드로이드 버전 decisions 2번과 같은 이유). 여러 Repository를 조합하는 로직이 생기면 그때 추가합니다.
