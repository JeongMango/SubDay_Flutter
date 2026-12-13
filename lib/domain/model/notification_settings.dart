import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/time/local_time.dart';

part 'notification_settings.freezed.dart';

/// 결제 알림 설정. 기본값은 앱을 처음 설치했을 때 값입니다.
@freezed
abstract class NotificationSettings with _$NotificationSettings {
  const factory NotificationSettings({
    @Default(true) bool enabled,

    /// 결제일 며칠 전에 알릴지. 0이면 결제일 당일
    @Default(1) int daysBefore,
    @Default(LocalTime(9, 0)) LocalTime time,
  }) = _NotificationSettings;

  /// 설정 화면에서 고를 수 있는 값
  static const daysBeforeOptions = [0, 1, 3, 7];
}
