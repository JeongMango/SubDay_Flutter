import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_settings_dto.freezed.dart';
part 'notification_settings_dto.g.dart';

/// 기기에 저장하는 알림 설정 모양. 저장 모양과 domain 모델을 나눠서,
/// 저장 형식을 바꿔도 화면과 계산 코드는 그대로 둡니다.
@freezed
abstract class NotificationSettingsDto with _$NotificationSettingsDto {
  const factory NotificationSettingsDto({
    required bool enabled,
    @JsonKey(name: 'days_before') required int daysBefore,

    /// 자정부터 센 분 (09:00 → 540)
    @JsonKey(name: 'minutes_of_day') required int minutesOfDay,
  }) = _NotificationSettingsDto;

  factory NotificationSettingsDto.fromJson(Map<String, Object?> json) =>
      _$NotificationSettingsDtoFromJson(json);
}
