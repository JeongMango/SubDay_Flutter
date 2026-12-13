import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';
import 'package:subday/feature/settings/settings_notifier.dart';

import '../../fakes/fake_settings_repository.dart';

void main() {
  late FakeSettingsRepository repository;

  setUp(() => repository = FakeSettingsRepository());

  Future<ProviderContainer> loaded() async {
    final c = ProviderContainer.test(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    c.listen(settingsNotifierProvider, (_, _) {}); // autoDispose라 살려 둠
    await c.read(settingsNotifierProvider.future);
    return c;
  }

  test('저장소의 설정을 그대로 보여 준다', () async {
    repository.current = const NotificationSettings(daysBefore: 3);
    final c = await loaded();

    expect(c.read(settingsNotifierProvider).value?.daysBefore, 3);
  });

  test('바꾸면 저장하고, 저장소가 흘려보낸 새 값이 상태가 된다', () async {
    final c = await loaded();
    final notifier = c.read(settingsNotifierProvider.notifier);

    expect(await notifier.setDaysBefore(7), isTrue);
    expect(await notifier.setTime(const LocalTime(20, 0)), isTrue);
    expect(await notifier.setEnabled(false), isTrue);
    await pumpEventQueue();

    const expected = NotificationSettings(
      enabled: false,
      daysBefore: 7,
      time: LocalTime(20, 0),
    );
    expect(repository.current, expected);
    expect(c.read(settingsNotifierProvider).value, expected);
  });

  test('저장에 실패하면 false이고 상태는 그대로', () async {
    final c = await loaded();
    repository.failNextSave = true;

    final saved = await c
        .read(settingsNotifierProvider.notifier)
        .setDaysBefore(3);
    await pumpEventQueue();

    expect(saved, isFalse);
    expect(c.read(settingsNotifierProvider).value?.daysBefore, 1);
  });
}
