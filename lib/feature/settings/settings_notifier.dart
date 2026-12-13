import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';

/// 설정 화면의 판단. 값은 저장소 스트림에서 받고, 바꿀 때는 저장합니다.
/// 저장에 성공하면 그 값을 바로 state에 넣습니다. 스트림이 새 값을 보내기 전에
/// 다음 변경이 오면(빠르게 두 번 누름) 옛 값에서 고쳐서 앞의 변경이 사라지기 때문입니다.
class SettingsNotifier extends StreamNotifier<NotificationSettings> {
  @override
  Stream<NotificationSettings> build() =>
      ref.watch(settingsRepositoryProvider).watchNotificationSettings();

  Future<bool> setEnabled(bool enabled) =>
      _save((s) => s.copyWith(enabled: enabled));

  Future<bool> setDaysBefore(int days) =>
      _save((s) => s.copyWith(daysBefore: days));

  Future<bool> setTime(LocalTime time) => _save((s) => s.copyWith(time: time));

  /// 저장에 실패하면 false. 화면이 안내 문구를 띄웁니다.
  Future<bool> _save(
    NotificationSettings Function(NotificationSettings current) change,
  ) async {
    final current = state.value;
    if (current == null) return false; // 아직 불러오는 중
    final next = change(current);
    final result = await ref
        .read(settingsRepositoryProvider)
        .saveNotificationSettings(next);
    if (result is! Success || !ref.mounted) return false;
    state = AsyncData(next);
    return true;
  }
}

final settingsNotifierProvider =
    StreamNotifierProvider.autoDispose<SettingsNotifier, NotificationSettings>(
      SettingsNotifier.new,
    );
