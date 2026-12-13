import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/billing/billing_calculator.dart';
import 'package:subday/domain/model/notification_settings.dart';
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

/// OS에 예약할 알림 한 건
@freezed
abstract class PlannedReminder with _$PlannedReminder {
  const factory PlannedReminder({
    /// 알림 번호. 같은 구독·회차면 항상 같은 번호 (구독 id × 10 + 회차)
    required int id,
    required Subscription subscription,
    required LocalDate billingDate,

    /// 알림을 띄울 기기 시각
    required DateTime notifyAt,

    /// 알림 날 기준 결제까지 남은 날. 0이면 당일
    required int daysUntilBilling,
  }) = _PlannedReminder;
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

  /// 구독마다 한 번에 예약해 둘 회차 수. 앱을 한동안 열지 않아도 알림이 끊기지 않게 합니다.
  static const occurrencesPerSubscription = 3;

  /// [now] 이후에 띄울 알림을 구독마다 [occurrencesPerSubscription]회차씩, 시각 순으로 돌려줍니다.
  /// 알림이 꺼져 있으면 빈 목록 (예약을 모두 지움).
  static List<PlannedReminder> plan(
    List<Subscription> subscriptions, {
    required DateTime now,
    required NotificationSettings settings,
  }) {
    if (!settings.enabled) return const [];
    final today = LocalDate.fromDateTime(now);
    final planned = <PlannedReminder>[];

    for (final subscription in subscriptions) {
      var from = today;
      var index = 0;
      while (index < occurrencesPerSubscription) {
        final reminderDate = BillingCalculator.nextReminderDate(
          subscription,
          today: from,
          daysBefore: settings.daysBefore,
        );
        from = reminderDate.plusDays(1);
        final notifyAt = DateTime(
          reminderDate.year,
          reminderDate.month,
          reminderDate.day,
          settings.time.hour,
          settings.time.minute,
        );
        if (!notifyAt.isAfter(now)) continue; // 오늘 알림 시각이 이미 지남

        final billingDate = BillingCalculator.nextBillingDate(
          subscription,
          today: reminderDate.plusDays(settings.daysBefore),
        );
        planned.add(
          PlannedReminder(
            id: subscription.id * 10 + index,
            subscription: subscription,
            billingDate: billingDate,
            notifyAt: notifyAt,
            daysUntilBilling: reminderDate.daysUntil(billingDate),
          ),
        );
        index++;
      }
    }
    return planned..sort((a, b) => a.notifyAt.compareTo(b.notifyAt));
  }
}
