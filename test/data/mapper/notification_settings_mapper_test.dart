import 'package:flutter_test/flutter_test.dart';
import 'package:subday/data/dto/notification_settings_dto.dart';
import 'package:subday/data/mapper/notification_settings_mapper.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';

void main() {
  test('domain → 저장 모양 → domain 으로 돌아오면 같은 값', () {
    const settings = NotificationSettings(
      enabled: false,
      daysBefore: 7,
      time: LocalTime(21, 5),
    );

    final dto = settings.toDto();

    expect(dto.minutesOfDay, 21 * 60 + 5);
    expect(dto.toDomain(), settings);
  });

  test('JSON 키는 snake_case로 저장한다', () {
    expect(const NotificationSettings().toDto().toJson(), {
      'enabled': true,
      'days_before': 1,
      'minutes_of_day': 540,
    });
  });

  test('고를 수 없는 값은 그 항목만 기본값으로 바꾼다', () {
    const broken = NotificationSettingsDto(
      enabled: false,
      daysBefore: 5, // 선택지(0,1,3,7)에 없음
      minutesOfDay: 24 * 60, // 하루를 넘음
    );

    expect(
      broken.toDomain(),
      const NotificationSettings(enabled: false), // 하루 전, 9시
    );
  });
}
