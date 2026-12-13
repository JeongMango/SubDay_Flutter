import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/billing/billing_calculator.dart';
import 'package:subday/domain/billing/currency_converter.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

part 'stats_state.freezed.dart';

/// 통계 화면이 그릴 값. 계산은 [StatsState.from] 한 곳에서 하고 화면은 그리기만 합니다.
@freezed
abstract class StatsState with _$StatsState {
  const factory StatsState({
    /// 이번 달부터 12개월, 그달에 실제로 결제되는 금액 (원)
    required List<MonthSpending> months,

    /// 한 달 환산 비용이 큰 순
    required List<SubscriptionShare> shares,

    /// 환율이 없어 합계에서 뺀 통화
    @Default(<Currency>{}) Set<Currency> missingRates,
  }) = _StatsState;

  const StatsState._();

  static const monthCount = 12;

  factory StatsState.from(
    List<Subscription> subscriptions, {
    required LocalDate today,
    required ExchangeRates? rates,
  }) {
    final missing = <Currency>{};
    final start = YearMonth.of(today);

    final months = [
      for (var i = 0; i < monthCount; i++)
        () {
          final month = start.plusMonths(i);
          final total = CurrencyConverter.sumInKrw(
            BillingCalculator.spendingInMonth(subscriptions, month),
            rates,
          );
          missing.addAll(total.missingRates);
          return MonthSpending(month: month, won: total.won);
        }(),
    ];

    final monthlyWon = {
      for (final s in subscriptions)
        s: CurrencyConverter.toKrw(
          BillingCalculator.monthlyEquivalent(s),
          rates,
        ),
    };
    for (final s in subscriptions) {
      if (monthlyWon[s] == null) missing.add(s.price.currency);
    }
    final sum = monthlyWon.values.whereType<int>().fold(0, (a, b) => a + b);
    final shares = [
      for (final s in subscriptions)
        SubscriptionShare(
          subscription: s,
          monthlyWon: monthlyWon[s],
          ratio: sum == 0 ? 0 : (monthlyWon[s] ?? 0) / sum,
        ),
    ]..sort(_byMonthlyWonDesc);

    return StatsState(months: months, shares: shares, missingRates: missing);
  }

  bool get isEmpty => shares.isEmpty;

  /// 12개월 합계 (원)
  int get yearTotal => months.fold(0, (sum, m) => sum + m.won);

  /// 한 달 평균 = 12개월 합계 / 12 (반올림)
  int get monthlyAverage => (yearTotal / monthCount).round();

  /// 막대 높이 기준
  int get maxMonthWon => months.fold(0, (m, e) => e.won > m ? e.won : m);
}

@freezed
abstract class MonthSpending with _$MonthSpending {
  const factory MonthSpending({required YearMonth month, required int won}) =
      _MonthSpending;
}

@freezed
abstract class SubscriptionShare with _$SubscriptionShare {
  const factory SubscriptionShare({
    required Subscription subscription,

    /// 한 달 환산 원화. 환율이 없으면 null
    required int? monthlyWon,

    /// 전체 한 달 환산 합계에서 차지하는 비율 (0~1)
    required double ratio,
  }) = _SubscriptionShare;
}

/// 금액 큰 순, 환율이 없는 것은 맨 뒤, 같으면 이름 순
int _byMonthlyWonDesc(SubscriptionShare a, SubscriptionShare b) {
  final byWon = (b.monthlyWon ?? -1).compareTo(a.monthlyWon ?? -1);
  return byWon != 0
      ? byWon
      : a.subscription.name.compareTo(b.subscription.name);
}
