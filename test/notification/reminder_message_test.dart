// 알림 문구. 사용자가 실제로 보는 글자라 화면 문구처럼 고정합니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/reminder/reminder_planner.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/notification/reminder_message.dart';

void main() {
  PlannedReminder reminder(int daysUntil, {Money? price}) => PlannedReminder(
    id: 10,
    subscription: Subscription(
      id: 1,
      name: '넷플릭스',
      price: price ?? Money.krw(17000),
      billingCycle: BillingCycle.monthly,
      firstBillingDate: LocalDate(2026, 1, 15),
    ),
    billingDate: LocalDate(2026, 3, 15),
    notifyAt: DateTime(2026, 3, 15 - daysUntil, 9),
    daysUntilBilling: daysUntil,
  );

  test('하루 전 알림', () {
    expect(ReminderMessage.title(reminder(1)), '넷플릭스 결제 D-1');
    expect(
      ReminderMessage.body(reminder(1)),
      '내일(3월 15일 (일)) 17,000원 결제 예정이에요',
    );
  });

  test('당일 알림', () {
    expect(ReminderMessage.title(reminder(0)), '넷플릭스 오늘 결제');
    expect(ReminderMessage.body(reminder(0)), '오늘 17,000원 결제 예정이에요');
  });

  test('일주일 전 알림', () {
    expect(ReminderMessage.title(reminder(7)), '넷플릭스 결제 D-7');
    expect(
      ReminderMessage.body(reminder(7)),
      '7일 뒤(3월 15일 (일)) 17,000원 결제 예정이에요',
    );
  });

  test('외화는 그 통화로 보여 준다', () {
    final usd = reminder(0, price: const Money(2000, Currency.usd));

    expect(ReminderMessage.body(usd), '오늘 \$20.00 결제 예정이에요');
  });
}
