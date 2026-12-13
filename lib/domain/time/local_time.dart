/// 하루 중 시각 (알림 시각). 분 단위까지만 씁니다.
final class LocalTime {
  const LocalTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  /// 하루 시작부터 몇 분째인지 (저장용)
  int get minutesOfDay => hour * 60 + minute;

  factory LocalTime.fromMinutesOfDay(int minutes) =>
      LocalTime(minutes ~/ 60, minutes % 60);

  @override
  bool operator ==(Object other) =>
      other is LocalTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
