import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/domain/reminder/reminder_planner.dart';

/// 알림에 보일 글자. 화면 문구처럼 테스트로 고정해 둡니다.
abstract final class ReminderMessage {
  /// 넷플릭스 결제 D-1 / 넷플릭스 오늘 결제
  static String title(PlannedReminder reminder) {
    final name = reminder.subscription.name;
    return reminder.daysUntilBilling == 0
        ? '$name 오늘 결제'
        : '$name 결제 ${DisplayFormat.dDay(reminder.daysUntilBilling)}';
  }

  /// 내일(3월 15일 (일)) 17,000원 결제 예정이에요
  /// ("원이/달러가"처럼 통화마다 조사가 달라지지 않게 "결제 예정"으로 끝냅니다)
  static String body(PlannedReminder reminder) {
    final price = DisplayFormat.money(reminder.subscription.price);
    final date = DisplayFormat.date(reminder.billingDate);
    final when = switch (reminder.daysUntilBilling) {
      0 => '오늘',
      1 => '내일($date)',
      final days => '$days일 뒤($date)',
    };
    return '$when $price 결제 예정이에요';
  }
}
