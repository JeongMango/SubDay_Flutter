import 'package:subday/domain/time/local_date.dart';

/// "지금"을 알려 주는 약속. 테스트에서는 날짜를 고정한 가짜를 넣습니다.
/// 코드 안에서 `DateTime.now()`를 직접 부르지 않고 이걸 씁니다.
abstract interface class Clock {
  DateTime now();
}

/// 실제 기기 시간
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

extension ClockToday on Clock {
  LocalDate today() => LocalDate.fromDateTime(now());
}
