// 설정 저장: 실제 DataSource + 메모리 키-값 저장소로 검사합니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/settings_local_datasource.dart';
import 'package:subday/data/dto/notification_settings_dto.dart';
import 'package:subday/data/repository/settings_repository_impl.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';

import '../../support/stream_recorder.dart';

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
  });

  SettingsRepositoryImpl repository() =>
      SettingsRepositoryImpl(PrefsSettingsLocalDataSource(prefs));

  test('저장한 적이 없으면 기본값 (켜짐, 하루 전, 오전 9시)', () async {
    final recorder = StreamRecorder(repository().watchNotificationSettings());
    await recorder.settle();

    expect(recorder.values, [const NotificationSettings()]);
  });

  test('저장하면 지켜보던 쪽에 바로 새 값이 나오고, 앱을 다시 열어도 남아 있다', () async {
    final repo = repository();
    final recorder = StreamRecorder(repo.watchNotificationSettings());
    await recorder.settle();

    const changed = NotificationSettings(
      daysBefore: 3,
      time: LocalTime(20, 30),
    );
    final result = await repo.saveNotificationSettings(changed);
    await recorder.settle();

    expect(result, isA<Success<void>>());
    expect(recorder.values.last, changed);

    // 새 인스턴스 = 앱 재시작
    final reopened = await repository().watchNotificationSettings().first;
    expect(reopened, changed);
  });

  test('읽는 도중 저장되면 옛 값이 새 값 뒤에 나오지 않는다', () async {
    final repo = repository();
    final recorder = StreamRecorder(repo.watchNotificationSettings());
    // settle 없이 바로 저장 → 첫 읽기보다 저장이 먼저 끝날 수 있음
    await repo.saveNotificationSettings(
      const NotificationSettings(enabled: false),
    );
    await recorder.settle();

    expect(recorder.values.last, const NotificationSettings(enabled: false));
  });

  test('저장 모양이 깨져 있으면 기본값', () async {
    await prefs.setString('notification_settings_v1', '{not json');

    final settings = await repository().watchNotificationSettings().first;

    expect(settings, const NotificationSettings());
  });

  test('저장에 실패하면 Failure(database)이고 새 값을 흘려보내지 않는다', () async {
    final repo = SettingsRepositoryImpl(_FailingDataSource());
    final recorder = StreamRecorder(repo.watchNotificationSettings());
    await recorder.settle();

    final result = await repo.saveNotificationSettings(
      const NotificationSettings(enabled: false),
    );
    await recorder.settle();

    expect(
      result,
      isA<Failure<void>>().having(
        (f) => f.error,
        'error',
        isA<DatabaseException>(),
      ),
    );
    expect(recorder.values, [const NotificationSettings()]);
  });
}

class _FailingDataSource implements SettingsLocalDataSource {
  @override
  Future<NotificationSettingsDto?> readNotificationSettings() async => null;

  @override
  Future<void> saveNotificationSettings(NotificationSettingsDto dto) =>
      Future.error(StateError('디스크 가득 참'));
}
