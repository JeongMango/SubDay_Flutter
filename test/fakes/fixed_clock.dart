import 'package:subday/domain/time/clock.dart';

/// 항상 같은 시각을 돌려주는 Clock. 테스트에서 "오늘"을 고정합니다.
class FixedClock implements Clock {
  FixedClock(this.fixed);

  DateTime fixed;

  @override
  DateTime now() => fixed;
}
