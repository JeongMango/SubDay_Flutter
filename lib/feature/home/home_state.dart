import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/billing/billing_calculator.dart';
import 'package:subday/domain/billing/currency_converter.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

part 'home_state.freezed.dart';

/// 홈 화면에 그릴 값. 로딩·에러는 `AsyncValue`가 맡으므로 여기에는 "다 불러온 뒤의 모양"만 둡니다.
@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    /// 다음 결제일이 가까운 순
    required List<HomeItem> items,

    /// 이번 달 예상 지출 (원화)
    required KrwTotal monthlyTotal,

    /// 외화를 환산했다면 그 환율의 갱신 시각 (화면에 "○월 ○일 기준"으로 표시)
    DateTime? ratesUpdatedAt,
  }) = _HomeState;

  /// 구독 목록과 오늘 날짜로 화면 값을 계산합니다. 순수 함수라 화면 없이 테스트합니다.
  factory HomeState.from(
    List<Subscription> subscriptions, {
    required LocalDate today,
    ExchangeRates? rates,
  }) {
    final items = [
      for (final subscription in subscriptions)
        _item(subscription, today, rates),
    ]..sort(_byNextBilling);

    final spending = BillingCalculator.spendingInMonth(
      subscriptions,
      YearMonth(today.year, today.month),
    );
    final hasForeign = subscriptions.any((s) => !s.price.isKrw);
    return HomeState(
      items: items,
      monthlyTotal: CurrencyConverter.sumInKrw(spending, rates),
      ratesUpdatedAt: hasForeign ? rates?.updatedAt : null,
    );
  }
}

/// 목록 한 줄
@freezed
abstract class HomeItem with _$HomeItem {
  const factory HomeItem({
    required Subscription subscription,
    required LocalDate nextBillingDate,

    /// 0이면 오늘 결제
    required int daysLeft,

    /// 외화 구독의 원화 환산액. 원화 구독이거나 환율이 없으면 null
    int? krwPrice,
  }) = _HomeItem;
}

HomeItem _item(
  Subscription subscription,
  LocalDate today,
  ExchangeRates? rates,
) {
  final next = BillingCalculator.nextBillingDate(subscription, today: today);
  final price = subscription.price;
  return HomeItem(
    subscription: subscription,
    nextBillingDate: next,
    daysLeft: today.daysUntil(next),
    krwPrice: price.isKrw ? null : CurrencyConverter.toKrw(price, rates),
  );
}

int _byNextBilling(HomeItem a, HomeItem b) {
  final byDate = a.nextBillingDate.compareTo(b.nextBillingDate);
  return byDate != 0
      ? byDate
      : a.subscription.name.compareTo(b.subscription.name);
}
