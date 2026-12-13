/// 시각 없이 날짜만 있는 값 (Kotlin의 `java.time.LocalDate`와 같은 역할).
///
/// Dart `DateTime`을 결제일 계산에 그대로 쓰지 않는 이유:
/// - `DateTime(2026, 2, 31)`은 2월 말일이 아니라 3월 3일로 넘어갑니다. 말일 결제가 틀어집니다.
/// - 시각과 시간대(서머타임)가 섞여 "하루 차이"가 23시간이 되는 경우가 있습니다.
///
/// 내부 계산은 UTC `DateTime`으로 해서 시간대 영향을 받지 않습니다.
final class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12, 'month는 1~12'),
      assert(day >= 1 && day <= daysInMonth(year, month), '그 달에 없는 날짜');

  /// 기기 시간의 년·월·일만 가져옵니다.
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// `2026-03-15` 형식.
  factory LocalDate.parse(String iso) {
    final parts = iso.split('-').map(int.parse).toList();
    return LocalDate(parts[0], parts[1], parts[2]);
  }

  final int year;
  final int month;
  final int day;

  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day; // 다음 달 0일 = 이번 달 말일

  DateTime get _utc => DateTime.utc(year, month, day);

  LocalDate plusDays(int days) {
    final d = DateTime.utc(year, month, day + days);
    return LocalDate(d.year, d.month, d.day);
  }

  LocalDate plusWeeks(int weeks) => plusDays(weeks * 7);

  /// 달을 더하고, 그 달에 같은 날이 없으면 말일로 맞춥니다. (1/31 + 1개월 = 2/28)
  LocalDate plusMonths(int months) {
    final total = year * 12 + (month - 1) + months;
    final newYear = total ~/ 12;
    final newMonth = total % 12 + 1;
    final maxDay = daysInMonth(newYear, newMonth);
    return LocalDate(newYear, newMonth, day <= maxDay ? day : maxDay);
  }

  /// 윤년 2/29 + 1년 = 2/28
  LocalDate plusYears(int years) => plusMonths(years * 12);

  /// [other]까지 남은 날 수. [other]가 과거면 음수.
  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  int compareTo(LocalDate other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `2026-03-05` 형식 (DB 저장과 백업에 그대로 씀)
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// 년·월 (이번 달 지출 계산에 씀)
final class YearMonth {
  const YearMonth(this.year, this.month);

  final int year;
  final int month;

  factory YearMonth.of(LocalDate date) => YearMonth(date.year, date.month);

  /// 12월 + 1 → 다음 해 1월
  YearMonth plusMonths(int months) {
    final index = year * 12 + (month - 1) + months;
    return YearMonth(index ~/ 12, index % 12 + 1);
  }

  LocalDate get firstDay => LocalDate(year, month, 1);
  LocalDate get lastDay =>
      LocalDate(year, month, LocalDate.daysInMonth(year, month));

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
