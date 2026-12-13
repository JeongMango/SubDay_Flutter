import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/notification/notification_scheduler.dart';
import 'package:subday/notification/reminder_sync.dart';

/// 실제 기기 알림. 테스트에서는 가짜로 바꿉니다.
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => LocalNotificationScheduler(),
);

/// 앱이 켜져 있는 동안 구독·설정을 지켜보며 예약 알림을 맞춥니다.
/// `app.dart`가 watch해서 살려 둡니다.
final reminderSyncProvider = Provider<ReminderSync>((ref) {
  final sync =
      ReminderSync(
        ref.watch(notificationSchedulerProvider),
        ref.watch(clockProvider),
      )..start(
        subscriptions: ref
            .watch(subscriptionRepositoryProvider)
            .watchSubscriptions(),
        settings: ref
            .watch(settingsRepositoryProvider)
            .watchNotificationSettings(),
      );
  ref.onDispose(sync.dispose);
  return sync;
});

/// 알림 권한이 있는지. 설정 화면이 안내 문구를 띄울지 정할 때 씁니다.
final notificationPermissionProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationSchedulerProvider).isPermitted(),
);
