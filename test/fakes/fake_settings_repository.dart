import 'dart:async';

import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/repository/settings_repository.dart';

/// 메모리에 설정을 들고 있는 가짜 저장소
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this.current = const NotificationSettings()]);

  NotificationSettings current;
  final _changes = StreamController<NotificationSettings>.broadcast();

  /// true면 다음 저장이 실패합니다
  bool failNextSave = false;

  @override
  Stream<NotificationSettings> watchNotificationSettings() async* {
    yield current;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> saveNotificationSettings(
    NotificationSettings settings,
  ) async {
    if (failNextSave) {
      failNextSave = false;
      return const Result.failure(AppException.database(message: '저장 실패'));
    }
    current = settings;
    _changes.add(settings);
    return const Result.success(null);
  }
}
