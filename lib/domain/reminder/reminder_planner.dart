import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/billing/billing_calculator.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/domain/time/local_time.dart';

part 'reminder_planner.freezed.dart';

/// 알림 한 건에 필요한 값
@freezed
abstract class Reminder with _$Reminder {
  const factory Reminder({
    required Subscription subscription,
    required LocalDate billingDate,

    /// 0이면 오늘 결제
    required int daysUntilBilling,
  }) = _Reminder;
}

/// 알림 규칙. 규칙은 `test/domain/reminder/reminder_planner_test.dart`가 정의합니다.
/// 알림을 실제로 띄우는 일은 `lib/notification`이 하고, 여기는 "누구에게, 언제"만 계산합니다.
abstract final class ReminderPlanner {
  /// 오늘이 알림일인 구독
  static List<Reminder> remindersFor(
    List<Subscription> subscriptions, {
    required LocalDate today,
    required int daysBefore,
  }) {
    return [
      for (final subscription in subscriptions)
        if (BillingCalculator.nextReminderDate(
              subscription,
              today: today,
              daysBefore: daysBefore,
            ) ==
            today)
          _reminder(subscription, today, daysBefore),
    ];
  }

  static Reminder _reminder(
    Subscription subscription,
    LocalDate today,
    int daysBefore,
  ) {
    final billingDate = BillingCalculator.nextBillingDate(
      subscription,
      today: today.plusDays(daysBefore),
    );
    return Reminder(
      subscription: subscription,
      billingDate: billingDate,
      daysUntilBilling: today.daysUntil(billingDate),
    );
  }

  /// 다음에 알림을 확인할 시각. 오늘 알림 시각이 아직 안 됐으면 오늘, 지났거나 같으면 내일
  static DateTime nextRunAt(DateTime now, LocalTime time) {
    final todayAtTime = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    return now.isBefore(todayAtTime)
        ? todayAtTime
        : DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
  }
}
