import 'dart:async';

import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/reminder/reminder_planner.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/notification/notification_scheduler.dart';

/// 구독 목록이나 알림 설정이 바뀔 때마다 예약 알림을 통째로 다시 맞춥니다.
///
/// 바뀐 것만 고치지 않고 매번 "모두 지우고 다시 예약"하는 이유:
/// 구독 수십 개 × 3회차라 비용이 작고, 수정·삭제·설정 변경을 따로 처리하다 생기는
/// "지운 구독의 알림이 남는" 종류의 버그가 원천적으로 없어집니다.
class ReminderSync {
  ReminderSync(this._scheduler, this._clock);

  final NotificationScheduler _scheduler;
  final Clock _clock;

  List<Subscription>? _subscriptions;
  NotificationSettings? _settings;
  final _subscriptionsOfStreams = <StreamSubscription<Object?>>[];

  /// 예약 작업을 한 줄로 세웁니다. 앞의 예약이 끝나기 전에 다음 값이 와도 섞이지 않게 합니다.
  Future<void> _queue = Future.value();
  bool _askedPermission = false;

  /// 두 값이 모두 한 번 이상 도착해야 예약을 시작합니다 (빈 목록으로 지웠다가 다시 예약하지 않게).
  void start({
    required Stream<List<Subscription>> subscriptions,
    required Stream<NotificationSettings> settings,
  }) {
    _subscriptionsOfStreams
      ..add(
        subscriptions.listen((value) {
          _subscriptions = value;
          _schedule();
        }, onError: (Object _) {}), // 목록을 못 읽으면 기존 예약을 그대로 둡니다
      )
      ..add(
        settings.listen((value) {
          _settings = value;
          _schedule();
        }, onError: (Object _) {}),
      );
  }

  /// 마지막으로 맡긴 예약까지 끝날 때를 알려 줍니다 (테스트용)
  Future<void> get idle => _queue;

  void _schedule() {
    final subscriptions = _subscriptions;
    final settings = _settings;
    if (subscriptions == null || settings == null) return;
    _queue = _queue.then((_) => _apply(subscriptions, settings));
  }

  Future<void> _apply(
    List<Subscription> subscriptions,
    NotificationSettings settings,
  ) async {
    try {
      final planned = ReminderPlanner.plan(
        subscriptions,
        now: _clock.now(),
        settings: settings,
      );
      // 알림을 받을 구독이 처음 생겼을 때 한 번만 권한을 묻습니다 (빈 앱을 열자마자 묻지 않음)
      if (planned.isNotEmpty && !_askedPermission) {
        _askedPermission = true;
        await _scheduler.requestPermission();
      }
      await _scheduler.replaceAll(planned);
    } on Object {
      // 예약 실패가 앱을 멈추게 하지 않습니다. 다음 변경이나 다음 실행 때 다시 맞춥니다.
    }
  }

  Future<void> dispose() async {
    for (final s in _subscriptionsOfStreams) {
      await s.cancel();
    }
  }
}
