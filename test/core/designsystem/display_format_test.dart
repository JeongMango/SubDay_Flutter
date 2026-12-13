import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/domain/time/local_time.dart';

void main() {
  group('금액', () {
    test('원화는 천 단위 쉼표와 "원"', () {
      expect(DisplayFormat.money(Money.krw(17000)), '17,000원');
      expect(DisplayFormat.money(Money.krw(1234567)), '1,234,567원');
      expect(DisplayFormat.money(Money.krw(0)), '0원');
    });

    test('달러는 기호와 소수점 둘째 자리', () {
      expect(DisplayFormat.money(const Money(999, Currency.usd)), r'$9.99');
      expect(DisplayFormat.money(const Money(2000, Currency.usd)), r'$20.00');
      expect(
        DisplayFormat.money(const Money(123405, Currency.usd)),
        r'$1,234.05',
      );
    });

    test('엔화는 소수점 없이', () {
      expect(DisplayFormat.money(const Money(1500, Currency.jpy)), '¥1,500');
    });
  });

  group('날짜', () {
    test('월, 일, 요일', () {
      expect(DisplayFormat.date(LocalDate(2026, 3, 15)), '3월 15일 (일)');
      expect(DisplayFormat.date(LocalDate(2026, 12, 14)), '12월 14일 (월)');
    });

    test('D-day', () {
      expect(DisplayFormat.dDay(0), '오늘');
      expect(DisplayFormat.dDay(3), 'D-3');
    });
  });

  group('알림 설정', () {
    test('시각은 오전/오후 12시간제, 분은 두 자리', () {
      expect(DisplayFormat.time(const LocalTime(9, 0)), '오전 9:00');
      expect(DisplayFormat.time(const LocalTime(13, 5)), '오후 1:05');
      expect(DisplayFormat.time(const LocalTime(0, 0)), '오전 12:00');
      expect(DisplayFormat.time(const LocalTime(12, 30)), '오후 12:30');
    });

    test('며칠 전', () {
      expect(DisplayFormat.daysBefore(0), '결제일 당일');
      expect(DisplayFormat.daysBefore(3), '3일 전');
    });
  });
}
