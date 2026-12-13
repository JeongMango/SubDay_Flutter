import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/domain/time/local_time.dart';

/// 화면에 보여 줄 글자 형식. 여러 화면이 같이 쓰므로 core에 둡니다.
abstract final class DisplayFormat {
  /// 17,000원 / $9.99 / €12.00 / ¥1,500
  static String money(Money money) {
    final currency = money.currency;
    final digits = currency.fractionDigits;
    final unit = money.amountMinor ~/ currency.minorPerUnit;
    final fraction = money.amountMinor % currency.minorPerUnit;
    final number = digits == 0
        ? _groupThousands(unit)
        : '${_groupThousands(unit)}.${fraction.toString().padLeft(digits, '0')}';
    return currency == Currency.krw ? '$number원' : '${currency.symbol}$number';
  }

  /// 원화 합계: 133,000원
  static String won(int won) => money(Money.krw(won));

  /// 3월 15일 (일)
  static String date(LocalDate date) =>
      '${date.month}월 ${date.day}일 (${_weekday(date)})';

  /// 2026. 3. 15.
  static String fullDate(LocalDate date) =>
      '${date.year}. ${date.month}. ${date.day}.';

  /// 오늘 / D-3
  static String dDay(int daysLeft) => daysLeft == 0 ? '오늘' : 'D-$daysLeft';

  /// 오전 9:00 / 오후 1:05 / 오전 12:00(자정)
  static String time(LocalTime time) {
    final period = time.hour < 12 ? '오전' : '오후';
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$period $hour12:${time.minute.toString().padLeft(2, '0')}';
  }

  /// 결제일 당일 / 1일 전
  static String daysBefore(int days) => days == 0 ? '결제일 당일' : '$days일 전';

  static String cycle(BillingCycle cycle) => switch (cycle) {
    BillingCycle.weekly => '매주',
    BillingCycle.monthly => '매달',
    BillingCycle.yearly => '매년',
  };

  static String _weekday(LocalDate date) {
    const names = ['월', '화', '수', '목', '금', '토', '일'];
    return names[DateTime.utc(date.year, date.month, date.day).weekday - 1];
  }

  static String _groupThousands(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}
