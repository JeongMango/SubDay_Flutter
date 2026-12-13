// 알림 규칙. "오늘 누구에게 알릴지"와 "다음에 언제 확인할지"를 정의합니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/reminder/reminder_planner.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/domain/time/local_time.dart';

void main() {
  final today = LocalDate(2026, 10, 28);

  group('오늘 알릴 구독 고르기', () {
    test('3일 전 설정이면 결제일이 3일 남은 구독만 고른다', () {
      final subscriptions = [
        _subscription(1, first: LocalDate(2026, 1, 31)), // 10/31, 3일 남음
        _subscription(2, first: LocalDate(2026, 1, 30)), // 10/30, 2일 남음
        _subscription(3, first: LocalDate(2026, 1, 28)), // 오늘 결제
      ];

      final reminders = ReminderPlanner.remindersFor(
        subscriptions,
        today: today,
        daysBefore: 3,
      );

      expect(reminders.map((r) => r.subscription.id), [1]);
      expect(reminders.single.billingDate, LocalDate(2026, 10, 31));
      expect(reminders.single.daysUntilBilling, 3);
    });

    test('당일 설정이면 오늘 결제하는 구독을 고른다', () {
      final subscriptions = [
        _subscription(1, first: LocalDate(2026, 1, 28)),
        _subscription(2, first: LocalDate(2026, 1, 29)),
      ];

      final reminders = ReminderPlanner.remindersFor(
        subscriptions,
        today: today,
        daysBefore: 0,
      );

      expect(reminders.map((r) => r.subscription.id), [1]);
      expect(reminders.single.daysUntilBilling, 0);
    });

    test('무료 체험 중이면 체험 종료일을 결제일로 본다', () {
      final trial = _subscription(
        1,
        first: LocalDate(2026, 10, 1),
      ).copyWith(freeTrialEndDate: LocalDate(2026, 10, 29));

      final reminders = ReminderPlanner.remindersFor(
        [trial],
        today: today,
        daysBefore: 1,
      );

      expect(reminders.single.billingDate, LocalDate(2026, 10, 29));
    });

    test('말일 결제는 짧은 달의 말일 기준으로 알린다', () {
      // 1/31 결제 → 2026년 2월은 2/28 결제 → 1일 전 알림은 2/27
      final reminders = ReminderPlanner.remindersFor(
        [_subscription(1, first: LocalDate(2026, 1, 31))],
        today: LocalDate(2026, 2, 27),
        daysBefore: 1,
      );

      expect(reminders.single.billingDate, LocalDate(2026, 2, 28));
    });

    test('알릴 구독이 없으면 빈 목록', () {
      final reminders = ReminderPlanner.remindersFor(
        [_subscription(1, first: LocalDate(2026, 1, 15))],
        today: today,
        daysBefore: 1,
      );

      expect(reminders, isEmpty);
    });
  });

  group('다음 확인 시각', () {
    const nine = LocalTime(9, 0);

    test('알림 시각 전이면 오늘 그 시각에 확인한다', () {
      expect(
        ReminderPlanner.nextRunAt(DateTime(2026, 10, 28, 8, 30), nine),
        DateTime(2026, 10, 28, 9),
      );
    });

    test('알림 시각이 지났거나 같으면 내일 그 시각에 확인한다', () {
      expect(
        ReminderPlanner.nextRunAt(DateTime(2026, 10, 28, 9), nine),
        DateTime(2026, 10, 29, 9),
      );
      expect(
        ReminderPlanner.nextRunAt(DateTime(2026, 10, 28, 21, 15), nine),
        DateTime(2026, 10, 29, 9),
      );
    });

    test('월말이면 다음 달 1일로 넘어간다', () {
      expect(
        ReminderPlanner.nextRunAt(DateTime(2026, 10, 31, 22), nine),
        DateTime(2026, 11, 1, 9),
      );
    });
  });
}

Subscription _subscription(int id, {required LocalDate first}) => Subscription(
  id: id,
  name: '구독$id',
  price: Money.krw(10000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: first,
);
