// 구독·설정이 바뀌면 예약 알림이 그에 맞게 바뀌는지. 기기 대신 가짜 예약기를 씁니다.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/notification/reminder_sync.dart';

import '../fakes/fake_notification_scheduler.dart';
import '../fakes/fixed_clock.dart';

void main() {
  late FakeNotificationScheduler scheduler;
  late StreamController<List<Subscription>> subscriptions;
  late StreamController<NotificationSettings> settings;
  late ReminderSync sync;

  setUp(() {
    scheduler = FakeNotificationScheduler();
    subscriptions = StreamController();
    settings = StreamController();
    sync = ReminderSync(scheduler, FixedClock(DateTime(2026, 3, 10, 12)))
      ..start(subscriptions: subscriptions.stream, settings: settings.stream);
    addTearDown(sync.dispose);
  });

  Future<void> settle() async {
    await pumpEventQueue();
    await sync.idle;
  }

  test('구독과 설정이 모두 도착하기 전에는 예약을 건드리지 않는다', () async {
    subscriptions.add([_netflix]);
    await settle();

    expect(scheduler.replaceCount, 0);
  });

  test('구독이 있으면 3회차를 예약하고, 처음 한 번 권한을 묻는다', () async {
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();

    expect(scheduler.scheduled.map((r) => r.notifyAt), [
      DateTime(2026, 3, 14, 9),
      DateTime(2026, 4, 14, 9),
      DateTime(2026, 5, 14, 9),
    ]);
    expect(scheduler.permissionRequests, 1);

    subscriptions.add([_netflix, _netflix.copyWith(id: 2)]);
    await settle();

    expect(scheduler.scheduled, hasLength(6));
    expect(scheduler.permissionRequests, 1, reason: '권한은 한 번만 묻는다');
  });

  test('구독이 없으면 권한을 묻지 않는다 (빈 앱을 열자마자 묻지 않음)', () async {
    subscriptions.add([]);
    settings.add(const NotificationSettings());
    await settle();

    expect(scheduler.replaceCount, 1);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.permissionRequests, 0);
  });

  test('구독을 지우면 그 알림도 사라진다', () async {
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();

    subscriptions.add([]);
    await settle();

    expect(scheduler.scheduled, isEmpty);
  });

  test('설정을 바꾸면 새 시각으로 다시 예약한다', () async {
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();

    settings.add(const NotificationSettings(daysBefore: 3));
    await settle();

    expect(scheduler.scheduled.first.notifyAt, DateTime(2026, 3, 12, 9));
  });

  test('알림을 끄면 예약을 모두 지운다', () async {
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();

    settings.add(const NotificationSettings(enabled: false));
    await settle();

    expect(scheduler.scheduled, isEmpty);
  });

  test('예약이 한 번 실패해도 다음 변경 때 다시 맞춘다', () async {
    scheduler.failReplace = true;
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();
    expect(scheduler.scheduled, isEmpty);

    scheduler.failReplace = false;
    subscriptions.add([_netflix]);
    await settle();

    expect(scheduler.scheduled, hasLength(3));
  });

  test('구독 목록을 못 읽으면 기존 예약을 그대로 둔다', () async {
    subscriptions.add([_netflix]);
    settings.add(const NotificationSettings());
    await settle();

    subscriptions.addError(StateError('DB 오류'));
    await settle();

    expect(scheduler.scheduled, hasLength(3));
    expect(scheduler.replaceCount, 1);
  });
}

final _netflix = Subscription(
  id: 1,
  name: '넷플릭스',
  price: Money.krw(17000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: LocalDate(2026, 1, 15),
);
