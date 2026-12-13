import 'package:subday/data/dto/notification_settings_dto.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';

extension NotificationSettingsDtoMapper on NotificationSettingsDto {
  /// 저장된 값이 고를 수 없는 값이면(예전 버전, 손상) 그 항목만 기본값으로 바꿉니다.
  /// 설정 하나가 이상하다고 알림 전체를 멈추지 않기 위해서입니다.
  NotificationSettings toDomain() {
    const defaults = NotificationSettings();
    final validDays = NotificationSettings.daysBeforeOptions.contains(
      daysBefore,
    );
    final validMinutes = minutesOfDay >= 0 && minutesOfDay < 24 * 60;
    return NotificationSettings(
      enabled: enabled,
      daysBefore: validDays ? daysBefore : defaults.daysBefore,
      time: validMinutes
          ? LocalTime(minutesOfDay ~/ 60, minutesOfDay % 60)
          : defaults.time,
    );
  }
}

extension NotificationSettingsMapper on NotificationSettings {
  NotificationSettingsDto toDto() => NotificationSettingsDto(
    enabled: enabled,
    daysBefore: daysBefore,
    minutesOfDay: time.minutesOfDay,
  );
}
