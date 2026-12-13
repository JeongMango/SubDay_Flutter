import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/home/home_state.dart';

void main() {
  final today = LocalDate(2026, 3, 10);

  test('다음 결제일이 가까운 순으로 정렬하고 남은 날을 계산한다', () {
    final state = HomeState.from([
      _sub(1, '유튜브', first: LocalDate(2026, 1, 25)), // 3/25
      _sub(2, '넷플릭스', first: LocalDate(2026, 1, 10)), // 오늘
      _sub(3, '멜론', first: LocalDate(2026, 1, 13)), // 3/13
    ], today: today);

    expect(state.items.map((i) => i.subscription.name), ['넷플릭스', '멜론', '유튜브']);
    expect(state.items.map((i) => i.daysLeft), [0, 3, 15]);
    expect(state.items.first.nextBillingDate, LocalDate(2026, 3, 10));
  });

  test('결제일이 같으면 이름 순', () {
    final state = HomeState.from([
      _sub(1, '유튜브', first: LocalDate(2026, 1, 15)),
      _sub(2, '넷플릭스', first: LocalDate(2026, 2, 15)),
    ], today: today);

    expect(state.items.map((i) => i.subscription.name), ['넷플릭스', '유튜브']);
  });

  test('이번 달 예상 지출은 원화 합계, 환율이 없는 통화는 따로 알린다', () {
    final subscriptions = [
      _sub(1, '넷플릭스', first: LocalDate(2026, 1, 15)),
      _sub(
        2,
        'ChatGPT',
        first: LocalDate(2026, 1, 20),
        price: const Money(2000, Currency.usd),
      ),
    ];

    final withoutRates = HomeState.from(subscriptions, today: today);
    expect(withoutRates.monthlyTotal.won, 17000);
    expect(withoutRates.monthlyTotal.missingRates, {Currency.usd});

    final withRates = HomeState.from(
      subscriptions,
      today: today,
      rates: ExchangeRates(
        krwPerUnit: {Currency.usd: 1400},
        updatedAt: DateTime.utc(2026, 3, 10),
      ),
    );
    expect(withRates.monthlyTotal.won, 17000 + 28000);
    expect(withRates.monthlyTotal.missingRates, isEmpty);
  });

  test('외화 구독은 원화 환산액과 환율 기준 시각을 함께 준다', () {
    final updatedAt = DateTime.utc(2026, 3, 9);
    final state = HomeState.from(
      [
        _sub(1, '넷플릭스', first: LocalDate(2026, 1, 15)),
        _sub(
          2,
          'ChatGPT',
          first: LocalDate(2026, 1, 20),
          price: const Money(2000, Currency.usd),
        ),
      ],
      today: today,
      rates: ExchangeRates(
        krwPerUnit: {Currency.usd: 1400},
        updatedAt: updatedAt,
      ),
    );

    final byName = {for (final i in state.items) i.subscription.name: i};
    expect(byName['ChatGPT']?.krwPrice, 28000);
    expect(byName['넷플릭스']?.krwPrice, isNull, reason: '원화는 환산하지 않음');
    expect(state.ratesUpdatedAt, updatedAt);
  });

  test('원화 구독뿐이면 환율 기준 시각을 보여 주지 않는다', () {
    final state = HomeState.from(
      [_sub(1, '넷플릭스', first: LocalDate(2026, 1, 15))],
      today: today,
      rates: ExchangeRates(krwPerUnit: const {}, updatedAt: DateTime.utc(2026)),
    );

    expect(state.ratesUpdatedAt, isNull);
  });

  test('구독이 없으면 빈 목록, 합계 0원', () {
    final state = HomeState.from([], today: today);

    expect(state.items, isEmpty);
    expect(state.monthlyTotal.won, 0);
  });
}

Subscription _sub(
  int id,
  String name, {
  required LocalDate first,
  Money? price,
}) => Subscription(
  id: id,
  name: name,
  price: price ?? Money.krw(17000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: first,
);
