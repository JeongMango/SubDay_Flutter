// 결제일 계산 규칙. docs/plan.md 5장 "결제일 계산 규칙" 표의 번호와 같습니다.
// 이 테스트가 곧 규칙 문서입니다. 규칙을 바꾸려면 테스트부터 바꿉니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/billing/billing_calculator.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

void main() {
  group('다음 결제일', () {
    test('1 월 결제 - 오늘 이후 가장 가까운 결제일', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 15));
      expect(_next(sub, today: _d(2026, 3, 10)), _d(2026, 3, 15));
    });

    test('2 오늘이 결제일이면 오늘', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 15));
      expect(_next(sub, today: _d(2026, 3, 15)), _d(2026, 3, 15));
    });

    test('3 31일 결제는 평년 2월에 28일', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 31));
      expect(_next(sub, today: _d(2026, 2, 1)), _d(2026, 2, 28));
    });

    test('4 31일 결제는 윤년 2월에 29일', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2028, 1, 31));
      expect(_next(sub, today: _d(2028, 2, 1)), _d(2028, 2, 29));
    });

    test('5 2월에 28일로 당겨져도 3월에는 다시 31일', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 31));
      expect(_next(sub, today: _d(2026, 3, 1)), _d(2026, 3, 31));
    });

    test('6 윤년 2월 29일 연 결제는 다음 해 2월 28일', () {
      final sub = _subscription(BillingCycle.yearly, first: _d(2028, 2, 29));
      expect(_next(sub, today: _d(2028, 3, 1)), _d(2029, 2, 28));
    });

    test('7 주 결제는 다음 주 같은 요일', () {
      final sub = _subscription(
        BillingCycle.weekly,
        first: _d(2026, 10, 5), // 월요일
      );
      expect(_next(sub, today: _d(2026, 10, 6)), _d(2026, 10, 12));
    });

    test('8 첫 결제일이 미래면 첫 결제일', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 12, 1));
      expect(_next(sub, today: _d(2026, 10, 21)), _d(2026, 12, 1));
    });

    test('여러 해가 지나도 회차를 정확히 찾는다', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2020, 1, 31));
      expect(_next(sub, today: _d(2026, 4, 1)), _d(2026, 4, 30));
    });
  });

  group('알림일', () {
    test('9 알림일이 이미 지났으면 다음 회차 알림으로', () {
      // 다음 결제 10/23까지 2일 남음. 3일 전 알림(10/20)은 지났으므로 다음 회차(11/23)의 3일 전.
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 23));
      expect(
        BillingCalculator.nextReminderDate(
          sub,
          today: _d(2026, 10, 21),
          daysBefore: 3,
        ),
        _d(2026, 11, 20),
      );
    });

    test('9-1 알림일이 오늘이면 오늘', () {
      final sub = _subscription(BillingCycle.monthly, first: _d(2026, 1, 24));
      expect(
        BillingCalculator.nextReminderDate(
          sub,
          today: _d(2026, 10, 21),
          daysBefore: 3,
        ),
        _d(2026, 10, 21),
      );
    });
  });

  group('무료 체험', () {
    test('10 무료 체험 종료일이 있으면 그날이 첫 결제일', () {
      final sub = _subscription(
        BillingCycle.monthly,
        first: _d(2026, 10, 1),
        freeTrialEnd: _d(2026, 10, 31),
      );
      expect(_next(sub, today: _d(2026, 10, 21)), _d(2026, 10, 31));
      expect(_next(sub, today: _d(2026, 11, 1)), _d(2026, 11, 30));
    });
  });

  group('월 환산 금액', () {
    test('11 연 결제의 월 환산은 12로 나눈 값', () {
      final sub = _subscription(BillingCycle.yearly, won: 120000);
      expect(BillingCalculator.monthlyEquivalent(sub), Money.krw(10000));
    });

    test('12 주 결제의 월 환산은 52주를 12달로 나누고 원 단위 반올림', () {
      // 10,000 × 52 / 12 = 43,333.33… → 43,333
      final sub = _subscription(BillingCycle.weekly, won: 10000);
      expect(BillingCalculator.monthlyEquivalent(sub), Money.krw(43333));
    });

    test('12-1 반올림은 0.5부터 올림', () {
      // 연 6원 / 12 = 0.5 → 1
      final sub = _subscription(BillingCycle.yearly, won: 6);
      expect(BillingCalculator.monthlyEquivalent(sub), Money.krw(1));
    });

    test('외화는 같은 통화로 환산한다 (연 \$119.88 → 월 \$9.99)', () {
      final sub = _subscription(
        BillingCycle.yearly,
        price: const Money(11988, Currency.usd),
      );
      expect(
        BillingCalculator.monthlyEquivalent(sub),
        const Money(999, Currency.usd),
      );
    });
  });

  group('이번 달 지출', () {
    test('13 이번 달에 실제로 결제일이 있는 것만 합산', () {
      final subscriptions = [
        _subscription(
          BillingCycle.monthly,
          won: 17000,
          first: _d(2026, 1, 15),
        ), // 10/15 ✅
        _subscription(
          BillingCycle.yearly,
          won: 39000,
          first: _d(2025, 11, 30),
        ), // 11/30 ❌
        _subscription(
          BillingCycle.yearly,
          won: 99000,
          first: _d(2025, 10, 3),
        ), // 10/3 ✅
        _subscription(
          BillingCycle.weekly,
          won: 1000,
          first: _d(2026, 10, 5),
        ), // 10/5,12,19,26 → 4번
        _subscription(
          BillingCycle.monthly,
          won: 5000,
          first: _d(2026, 11, 1),
        ), // 아직 시작 전 ❌
      ];

      expect(
        BillingCalculator.spendingInMonth(
          subscriptions,
          const YearMonth(2026, 10),
        ),
        {Currency.krw: 17000 + 99000 + 4 * 1000},
      );
    });

    test('13-1 통화가 다르면 따로 합산한다', () {
      final subscriptions = [
        _subscription(BillingCycle.monthly, won: 17000),
        _subscription(
          BillingCycle.monthly,
          price: const Money(2000, Currency.usd),
        ),
        _subscription(
          BillingCycle.monthly,
          price: const Money(299, Currency.usd),
        ),
      ];

      expect(
        BillingCalculator.spendingInMonth(
          subscriptions,
          const YearMonth(2026, 3),
        ),
        {Currency.krw: 17000, Currency.usd: 2299},
      );
    });
  });
}

LocalDate _d(int y, int m, int d) => LocalDate(y, m, d);

LocalDate _next(Subscription sub, {required LocalDate today}) =>
    BillingCalculator.nextBillingDate(sub, today: today);

Subscription _subscription(
  BillingCycle cycle, {
  int won = 10000,
  Money? price,
  LocalDate? first,
  LocalDate? freeTrialEnd,
}) => Subscription(
  id: 1,
  name: '테스트 구독',
  price: price ?? Money.krw(won),
  billingCycle: cycle,
  firstBillingDate: first ?? LocalDate(2026, 1, 1),
  freeTrialEndDate: freeTrialEnd,
);
