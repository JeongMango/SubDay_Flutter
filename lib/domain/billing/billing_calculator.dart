import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

/// 결제일과 금액 계산. 규칙은 `test/domain/billing/billing_calculator_test.dart`가 정의합니다.
/// "오늘"은 항상 파라미터로 받습니다. 안에서 `DateTime.now()`를 부르면 테스트에서 날짜를 고정할 수 없습니다.
abstract final class BillingCalculator {
  /// 오늘을 포함해 오늘 이후 가장 가까운 결제일
  static LocalDate nextBillingDate(
    Subscription subscription, {
    required LocalDate today,
  }) {
    final anchor = subscription.anchorDate;
    if (!anchor.isBefore(today)) return anchor;

    // 대략 몇 회차 지났는지에서 한 회차 덜 잡고 시작해, 오늘 이전이면 한 회차씩 넘깁니다.
    var n = _approxOccurrencesBetween(subscription.billingCycle, anchor, today);
    while (_occurrence(subscription, n).isBefore(today)) {
      n++;
    }
    return _occurrence(subscription, n);
  }

  /// 다음 알림일. 결제일 [daysBefore]일 전이며, 그날이 이미 지났으면 다음 회차의 알림일입니다.
  /// 알림일이 오늘이면 오늘을 돌려줍니다.
  static LocalDate nextReminderDate(
    Subscription subscription, {
    required LocalDate today,
    required int daysBefore,
  }) {
    var billingDate = nextBillingDate(subscription, today: today);
    while (billingDate.plusDays(-daysBefore).isBefore(today)) {
      billingDate = nextBillingDate(
        subscription,
        today: billingDate.plusDays(1),
      );
    }
    return billingDate.plusDays(-daysBefore);
  }

  /// 한 달 기준으로 환산한 금액 (같은 통화). 최소 단위에서 반올림(0.5 이상 올림)합니다.
  static Money monthlyEquivalent(Subscription subscription) {
    final amount = subscription.price.amountMinor;
    final monthly = switch (subscription.billingCycle) {
      BillingCycle.weekly => _divideHalfUp(amount * 52, 12),
      BillingCycle.monthly => amount,
      BillingCycle.yearly => _divideHalfUp(amount, 12),
    };
    return Money(monthly, subscription.price.currency);
  }

  /// [month]에 실제로 결제일이 있는 금액의 합을 통화별로 돌려줍니다.
  /// 주 결제는 그달의 결제 횟수만큼 더합니다. 원화 합계는 `CurrencyConverter`가 계산합니다.
  static Map<Currency, int> spendingInMonth(
    List<Subscription> subscriptions,
    YearMonth month,
  ) {
    final totals = <Currency, int>{};
    for (final subscription in subscriptions) {
      final count = _billingCountInMonth(subscription, month);
      if (count == 0) continue;
      final price = subscription.price;
      totals[price.currency] =
          (totals[price.currency] ?? 0) + price.amountMinor * count;
    }
    return totals;
  }

  static int _billingCountInMonth(Subscription subscription, YearMonth month) {
    var count = 0;
    var date = nextBillingDate(subscription, today: month.firstDay);
    while (!date.isAfter(month.lastDay)) {
      count++;
      date = nextBillingDate(subscription, today: date.plusDays(1));
    }
    return count;
  }

  /// n번째 결제일. 항상 기준일에서 n회차를 더해 계산합니다.
  /// 직전 결제일에서 한 달씩 더하면 1/31 → 2/28 → 3/28처럼 날짜가 줄어든 채로 굳기 때문입니다.
  static LocalDate _occurrence(Subscription subscription, int n) {
    final anchor = subscription.anchorDate;
    return switch (subscription.billingCycle) {
      BillingCycle.weekly => anchor.plusWeeks(n),
      BillingCycle.monthly => anchor.plusMonths(n),
      BillingCycle.yearly => anchor.plusYears(n),
    };
  }

  /// 지난 회차 수의 어림값. 실제보다 크면 안 되므로 한 회차 덜 잡습니다.
  static int _approxOccurrencesBetween(
    BillingCycle cycle,
    LocalDate from,
    LocalDate to,
  ) {
    final approx = switch (cycle) {
      BillingCycle.weekly => from.daysUntil(to) ~/ 7,
      BillingCycle.monthly =>
        (to.year - from.year) * 12 + (to.month - from.month),
      BillingCycle.yearly => to.year - from.year,
    };
    return approx > 0 ? approx - 1 : 0;
  }

  /// 양수 정수 나눗셈, 0.5 이상 올림
  static int _divideHalfUp(int value, int divisor) =>
      (value * 2 + divisor) ~/ (divisor * 2);
}
