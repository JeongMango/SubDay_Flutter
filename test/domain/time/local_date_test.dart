import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/time/local_date.dart';

void main() {
  group('LocalDate.plusMonths', () {
    test('Dart DateTime과 달리 넘치는 날은 말일로 맞춘다 (1/31 + 1개월 = 2/28)', () {
      // 비교: DateTime(2026, 2, 31)은 3월 3일이 됨
      expect(DateTime(2026, 2, 31), DateTime(2026, 3, 3));
      expect(LocalDate(2026, 1, 31).plusMonths(1), LocalDate(2026, 2, 28));
    });

    test('해를 넘긴다 (11/30 + 3개월 = 다음 해 2/28)', () {
      expect(LocalDate(2026, 11, 30).plusMonths(3), LocalDate(2027, 2, 28));
    });

    test('윤년 2/29 + 1년 = 2/28, + 4년 = 2/29', () {
      expect(LocalDate(2028, 2, 29).plusYears(1), LocalDate(2029, 2, 28));
      expect(LocalDate(2028, 2, 29).plusYears(4), LocalDate(2032, 2, 29));
    });
  });

  group('LocalDate 날짜 차이', () {
    test('달과 해를 넘겨도 정확한 날 수', () {
      expect(LocalDate(2026, 12, 30).daysUntil(LocalDate(2027, 1, 2)), 3);
      expect(LocalDate(2028, 2, 28).daysUntil(LocalDate(2028, 3, 1)), 2);
    });

    test('과거는 음수', () {
      expect(LocalDate(2026, 3, 10).daysUntil(LocalDate(2026, 3, 7)), -3);
    });

    test('plusDays로 달을 넘긴다', () {
      expect(LocalDate(2026, 1, 30).plusDays(3), LocalDate(2026, 2, 2));
      expect(LocalDate(2026, 3, 1).plusDays(-1), LocalDate(2026, 2, 28));
    });
  });

  group('LocalDate 값 비교와 문자열', () {
    test('같은 날짜는 같은 값', () {
      expect(LocalDate(2026, 3, 5), LocalDate(2026, 3, 5));
      expect(LocalDate(2026, 3, 5).hashCode, LocalDate(2026, 3, 5).hashCode);
    });

    test('ISO 문자열로 바꾸고 다시 읽는다', () {
      expect(LocalDate(2026, 3, 5).toString(), '2026-03-05');
      expect(LocalDate.parse('2026-03-05'), LocalDate(2026, 3, 5));
    });

    test('기기 시간에서 날짜만 가져온다', () {
      expect(
        LocalDate.fromDateTime(DateTime(2026, 3, 5, 23, 59)),
        LocalDate(2026, 3, 5),
      );
    });
  });

  group('YearMonth', () {
    test('달을 더하면 해가 넘어간다', () {
      expect(const YearMonth(2026, 12).plusMonths(1), const YearMonth(2027, 1));
      expect(const YearMonth(2026, 3).plusMonths(11), const YearMonth(2027, 2));
      expect(
        const YearMonth(2026, 1).plusMonths(-1),
        const YearMonth(2025, 12),
      );
    });

    test('날짜가 속한 달, 첫날과 말일', () {
      final month = YearMonth.of(LocalDate(2028, 2, 15));
      expect(month, const YearMonth(2028, 2));
      expect(month.lastDay, LocalDate(2028, 2, 29));
    });
  });
}
