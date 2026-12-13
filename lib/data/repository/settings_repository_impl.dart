import 'dart:async';

import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/settings_local_datasource.dart';
import 'package:subday/data/mapper/notification_settings_mapper.dart';
import 'package:subday/data/repository/repository_guard.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/repository/settings_repository.dart';

/// 설정 저장소 구현. 키-값 저장소는 Drift처럼 변경을 알려 주지 않으므로,
/// 저장에 성공하면 그 값을 직접 흘려보내 지켜보는 쪽(설정 화면, 알림 예약)이 바로 알게 합니다.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._local);

  final SettingsLocalDataSource _local;
  final _saved = StreamController<NotificationSettings>.broadcast();

  @override
  Stream<NotificationSettings> watchNotificationSettings() {
    final controller = StreamController<NotificationSettings>();
    StreamSubscription<NotificationSettings>? savedSubscription;
    var savedWhileReading = false;

    controller
      ..onListen = () {
        // 저장 알림을 먼저 구독하고 나서 읽습니다. 읽는 사이에 저장되면 읽은 값(옛 값)은 버립니다.
        savedSubscription = _saved.stream.listen((settings) {
          savedWhileReading = true;
          controller.add(settings);
        });
        _local.readNotificationSettings().then(
          (dto) {
            if (!savedWhileReading) {
              controller.add(dto?.toDomain() ?? const NotificationSettings());
            }
          },
          // 설정을 못 읽어도 알림은 기본값으로 계속 동작하게 합니다
          onError: (Object _) {
            if (!savedWhileReading) {
              controller.add(const NotificationSettings());
            }
          },
        );
      }
      ..onCancel = () => savedSubscription?.cancel();
    return controller.stream;
  }

  @override
  Future<Result<void>> saveNotificationSettings(
    NotificationSettings settings,
  ) async {
    final result = await guard(
      () => _local.saveNotificationSettings(settings.toDto()),
      otherwise: (e) => AppException.database(message: e.toString()),
    );
    if (result is Success) _saved.add(settings);
    return result;
  }
}
