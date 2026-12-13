import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:subday/domain/reminder/reminder_planner.dart';
import 'package:subday/notification/reminder_message.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// 기기에 알림을 예약하는 일. 플러그인을 직접 부르는 곳은 이 구현 하나뿐이고,
/// 나머지 코드(예약 동기화, 설정 화면)는 이 인터페이스만 알아서 가짜로 테스트할 수 있습니다.
abstract interface class NotificationScheduler {
  /// 예약해 둔 알림을 모두 지우고 [reminders]로 바꿉니다.
  Future<void> replaceAll(List<PlannedReminder> reminders);

  /// 알림 권한이 있는지 (안드로이드 13 미만은 항상 true)
  Future<bool> isPermitted();

  /// 권한을 묻습니다. 이미 거절했으면 창 없이 false가 나올 수 있습니다.
  Future<bool> requestPermission();
}

class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialized;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'billing_reminder',
      '결제 알림',
      channelDescription: '구독 결제일 전에 알려 줍니다',
      importance: Importance.defaultImportance,
    ),
  );

  /// 처음 쓸 때 한 번만 준비합니다 (시간대 데이터, 플러그인)
  Future<void> _ensureInitialized() => _initialized ??= () async {
    tz_data.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    await _ensureInitialized();
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      final at = reminder.notifyAt;
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: ReminderMessage.title(reminder),
        body: ReminderMessage.body(reminder),
        scheduledDate: tz.TZDateTime(
          tz.local,
          at.year,
          at.month,
          at.day,
          at.hour,
          at.minute,
        ),
        notificationDetails: _details,
        // 정확한 알람 권한(SCHEDULE_EXACT_ALARM) 없이 예약합니다. 몇 분 늦을 수 있지만
        // "내일 결제" 알림에는 충분하고, 사용자에게 특별 권한을 요구하지 않아도 됩니다.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<bool> isPermitted() async {
    await _ensureInitialized();
    return await _android?.areNotificationsEnabled() ?? true;
  }

  @override
  Future<bool> requestPermission() async {
    await _ensureInitialized();
    return await _android?.requestNotificationsPermission() ?? true;
  }
}
