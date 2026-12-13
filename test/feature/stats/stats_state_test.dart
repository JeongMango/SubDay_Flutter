// 통계 계산. 화면 없이 순수 함수로 검사합니다. 오늘 = 2026-03-10
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/stats/stats_state.dart';

void main() {
  final today = LocalDate(2026, 3, 10);
  final usd1400 = ExchangeRates(
    krwPerUnit: {Currency.usd: 1400},
    updatedAt: DateTime.utc(2026, 3, 9),
  );

  final netflix = _sub(
    1,
    '넷플릭스',
    Money.krw(17000),
    BillingCycle.monthly,
    LocalDate(2026, 1, 12),
  );
  final icloud = _sub(
    2,
    'iCloud',
    Money.krw(120000),
    BillingCycle.yearly,
    LocalDate(2026, 5, 1),
  );
  final chatgpt = _sub(
    3,
    'ChatGPT',
    const Money(2000, Currency.usd),
    BillingCycle.monthly,
    LocalDate(2026, 2, 14),
  );

  group('12개월 지출', () {
    final state = StatsState.from(
      [netflix, icloud, chatgpt],
      today: today,
      rates: usd1400,
    );

    test('이번 달부터 12개월 (해를 넘김)', () {
      expect(state.months.first.month, const YearMonth(2026, 3));
      expect(state.months.last.month, const YearMonth(2027, 2));
      expect(state.months, hasLength(12));
    });

    test('연 결제는 결제하는 달에만 잡힌다', () {
      final may = state.months.firstWhere(
        (m) => m.month == const YearMonth(2026, 5),
      );
      expect(may.won, 17000 + 120000 + 28000);
      expect(state.months.first.won, 17000 + 28000);
      expect(state.maxMonthWon, may.won);
    });

    test('12개월 합계와 한 달 평균', () {
      expect(state.yearTotal, 17000 * 12 + 120000 + 28000 * 12);
      expect(state.monthlyAverage, 55000);
      expect(state.missingRates, isEmpty);
    });
  });

  group('구독별 비중', () {
    test('한 달 환산 원화가 큰 순, 비율의 합은 1', () {
      final state = StatsState.from(
        [netflix, icloud, chatgpt],
        today: today,
        rates: usd1400,
      );

      expect(state.shares.map((s) => s.subscription.name), [
        'ChatGPT',
        '넷플릭스',
        'iCloud',
      ]);
      expect(state.shares.map((s) => s.monthlyWon), [28000, 17000, 10000]);
      expect(state.shares.first.ratio, closeTo(28000 / 55000, 1e-9));
      expect(
        state.shares.fold<double>(0, (sum, s) => sum + s.ratio),
        closeTo(1, 1e-9),
      );
    });

    test('환율이 없으면 그 구독은 맨 뒤, 비율 0, 합계에서 빠진다', () {
      final state = StatsState.from(
        [netflix, chatgpt],
        today: today,
        rates: null,
      );

      expect(state.shares.last.subscription.name, 'ChatGPT');
      expect(state.shares.last.monthlyWon, isNull);
      expect(state.shares.last.ratio, 0);
      expect(state.shares.first.ratio, 1);
      expect(state.missingRates, {Currency.usd});
      expect(state.yearTotal, 17000 * 12);
    });
  });

  test('주 결제는 그달의 결제 횟수만큼 (3월은 월요일 5번, 4월은 4번)', () {
    final gym = _sub(
      4,
      '헬스장',
      Money.krw(10000),
      BillingCycle.weekly,
      LocalDate(2026, 3, 2),
    );

    final state = StatsState.from([gym], today: today, rates: null);

    expect(state.months[0].won, 50000);
    expect(state.months[1].won, 40000);
    expect(state.shares.single.monthlyWon, 43333, reason: '52주 ÷ 12달');
  });

  test('구독이 없으면 비어 있고 합계는 0', () {
    final state = StatsState.from(const [], today: today, rates: null);

    expect(state.isEmpty, isTrue);
    expect(state.yearTotal, 0);
    expect(state.monthlyAverage, 0);
    expect(state.maxMonthWon, 0);
  });
}

Subscription _sub(
  int id,
  String name,
  Money price,
  BillingCycle cycle,
  LocalDate first,
) => Subscription(
  id: id,
  name: name,
  price: price,
  billingCycle: cycle,
  firstBillingDate: first,
);
