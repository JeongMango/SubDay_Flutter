import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/notification_settings.dart';

/// 앱 설정 저장소. 지금은 알림 설정만 있습니다.
abstract interface class SettingsRepository {
  /// 저장된 설정. 처음이면 기본값이 나오고, 저장할 때마다 새 값이 다시 나옵니다.
  Stream<NotificationSettings> watchNotificationSettings();

  Future<Result<void>> saveNotificationSettings(NotificationSettings settings);
}
