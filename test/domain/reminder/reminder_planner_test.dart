// 알림 규칙. "오늘 누구에게 알릴지"와 "다음에 언제 확인할지"를 정의합니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/notification_settings.dart';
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
  group('예약할 알림 목록 (plan)', () {
    const oneDayAtNine = NotificationSettings();
    // 매달 31일 결제 → 10/31, 11/30(말일), 12/31
    final monthEnd = _subscription(1, first: LocalDate(2026, 1, 31));

    test('구독마다 앞으로 3회차를 결제일 하루 전 9시로 예약한다', () {
      final planned = ReminderPlanner.plan(
        [monthEnd],
        now: DateTime(2026, 10, 28, 12),
        settings: oneDayAtNine,
      );

      expect(planned.map((p) => p.notifyAt), [
        DateTime(2026, 10, 30, 9),
        DateTime(2026, 11, 29, 9),
        DateTime(2026, 12, 30, 9),
      ]);
      expect(planned.map((p) => p.billingDate), [
        LocalDate(2026, 10, 31),
        LocalDate(2026, 11, 30),
        LocalDate(2026, 12, 31),
      ]);
      expect(planned.every((p) => p.daysUntilBilling == 1), isTrue);
    });

    test('알림 번호는 구독 id × 10 + 회차라서 다시 계산해도 같다', () {
      final planned = ReminderPlanner.plan(
        [monthEnd, _subscription(7, first: LocalDate(2026, 1, 5))],
        now: DateTime(2026, 10, 28, 12),
        settings: oneDayAtNine,
      );

      expect(planned.map((p) => p.id).toSet(), {10, 11, 12, 70, 71, 72});
    });

    test('오늘 알림 시각이 이미 지났으면 그 회차는 건너뛰고 다음 회차부터 3개', () {
      final planned = ReminderPlanner.plan(
        [monthEnd],
        now: DateTime(2026, 10, 30, 9), // 10/30 9:00 정각 = 이미 지난 것으로 봄
        settings: oneDayAtNine,
      );

      expect(planned.first.notifyAt, DateTime(2026, 11, 29, 9));
      expect(planned, hasLength(3));
      expect(planned.first.id, 10, reason: '건너뛴 회차는 번호를 쓰지 않는다');
    });

    test('오늘 알림 시각 전이면 오늘 알림도 예약한다', () {
      final planned = ReminderPlanner.plan(
        [monthEnd],
        now: DateTime(2026, 10, 30, 8, 59),
        settings: oneDayAtNine,
      );

      expect(planned.first.notifyAt, DateTime(2026, 10, 30, 9));
    });

    test('당일 알림, 저녁 8시 30분 설정', () {
      final planned = ReminderPlanner.plan(
        [monthEnd],
        now: DateTime(2026, 10, 28, 12),
        settings: const NotificationSettings(
          daysBefore: 0,
          time: LocalTime(20, 30),
        ),
      );

      expect(planned.first.notifyAt, DateTime(2026, 10, 31, 20, 30));
      expect(planned.first.daysUntilBilling, 0);
    });

    test('여러 구독은 알림 시각 순으로 섞어서 돌려준다', () {
      final planned = ReminderPlanner.plan(
        [monthEnd, _subscription(2, first: LocalDate(2026, 1, 15))],
        now: DateTime(2026, 10, 28, 12),
        settings: oneDayAtNine,
      );

      final times = planned.map((p) => p.notifyAt).toList();
      expect(times, [...times]..sort());
      expect(planned.first.subscription.id, 1); // 10/30
      expect(planned[1].subscription.id, 2); // 11/14
    });

    test('알림이 꺼져 있으면 빈 목록 (예약을 모두 지움)', () {
      final planned = ReminderPlanner.plan(
        [monthEnd],
        now: DateTime(2026, 10, 28, 12),
        settings: const NotificationSettings(enabled: false),
      );

      expect(planned, isEmpty);
    });

    test('무료 체험 중이면 체험 종료일 결제부터 알린다', () {
      final trial = _subscription(
        1,
        first: LocalDate(2026, 1, 31),
      ).copyWith(freeTrialEndDate: LocalDate(2026, 11, 20));

      final planned = ReminderPlanner.plan(
        [trial],
        now: DateTime(2026, 10, 28, 12),
        settings: oneDayAtNine,
      );

      expect(planned.first.billingDate, LocalDate(2026, 11, 20));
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
