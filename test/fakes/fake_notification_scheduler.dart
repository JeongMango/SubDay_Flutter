import 'package:subday/domain/reminder/reminder_planner.dart';
import 'package:subday/notification/notification_scheduler.dart';

/// 기기 대신 "지금 예약된 알림"을 메모리에 들고 있는 가짜
class FakeNotificationScheduler implements NotificationScheduler {
  FakeNotificationScheduler({
    this.permitted = true,
    this.grantOnRequest = true,
  });

  /// 마지막으로 예약한 목록
  List<PlannedReminder> scheduled = const [];
  int replaceCount = 0;
  int permissionRequests = 0;

  bool permitted;
  bool grantOnRequest;

  /// true면 예약할 때 예외를 던집니다
  bool failReplace = false;

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    if (failReplace) throw StateError('예약 실패');
    replaceCount++;
    scheduled = List.unmodifiable(reminders);
  }

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) permitted = true;
    return permitted;
  }
}
