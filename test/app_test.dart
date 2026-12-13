// 앱 전체 흐름 테스트. 실제 화면과 라우터를 쓰고, 저장소와 오늘 날짜만 가짜로 바꿉니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/app.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/notification_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

import 'fakes/fake_backup_repository.dart';
import 'fakes/fake_exchange_rate_repository.dart';
import 'fakes/fake_notification_scheduler.dart';
import 'fakes/fake_settings_repository.dart';
import 'fakes/fake_text_file_gateway.dart';
import 'fakes/fake_subscription_repository.dart';
import 'fakes/fixed_clock.dart';

void main() {
  late FakeSubscriptionRepository repository;
  late FakeExchangeRateRepository exchangeRates;
  late FakeSettingsRepository settings;
  late FakeNotificationScheduler scheduler;
  late FakeTextFileGateway files;

  Future<void> startApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noRetry,
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(repository),
          exchangeRateRepositoryProvider.overrideWithValue(exchangeRates),
          settingsRepositoryProvider.overrideWithValue(settings),
          notificationSchedulerProvider.overrideWithValue(scheduler),
          textFileGatewayProvider.overrideWithValue(files),
          backupRepositoryProvider.overrideWithValue(
            FakeBackupRepository(repository),
          ),
          clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 10))),
        ],
        child: const SubDayApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = FakeSubscriptionRepository();
    exchangeRates = FakeExchangeRateRepository.usd1400();
    settings = FakeSettingsRepository();
    scheduler = FakeNotificationScheduler();
    files = FakeTextFileGateway();
  });

  testWidgets('구독이 없으면 안내 문구가 보인다', (tester) async {
    await startApp(tester);

    expect(find.text('SubDay'), findsOneWidget);
    expect(find.text('등록된 구독이 없어요'), findsOneWidget);
  });

  testWidgets('목록은 결제일이 가까운 순, 위에 이번 달 지출', (tester) async {
    repository = FakeSubscriptionRepository([
      _sub(1, '유튜브', LocalDate(2026, 1, 25), 14900), // 3/25, D-15
      _sub(2, '넷플릭스', LocalDate(2026, 1, 12), 17000), // 3/12, D-2
    ]);
    await startApp(tester);

    expect(find.text('31,900원'), findsOneWidget);
    expect(find.text('D-2'), findsOneWidget);
    expect(find.text('3월 12일 (목)'), findsOneWidget);
    final netflixY = tester.getTopLeft(find.text('넷플릭스')).dy;
    final youtubeY = tester.getTopLeft(find.text('유튜브')).dy;
    expect(netflixY, lessThan(youtubeY));
  });

  testWidgets('추가 → 저장하면 홈으로 돌아와 목록에 보인다', (tester) async {
    await startApp(tester);

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit_name')), '넷플릭스');
    await tester.enterText(find.byKey(const Key('edit_amount')), '17000');
    await tester.tap(find.byKey(const Key('edit_save')));
    await tester.pumpAndSettle();

    expect(find.text('넷플릭스'), findsOneWidget);
    expect(find.text('매달 17,000원'), findsOneWidget);
    expect(find.text('오늘'), findsOneWidget, reason: '첫 결제일 기본값 = 오늘');
  });

  testWidgets('이름 없이 저장하면 입력칸에 에러가 보이고 저장하지 않는다', (tester) async {
    await startApp(tester);

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_save')));
    await tester.pump();

    expect(find.text('이름을 입력해 주세요'), findsOneWidget);
    expect(repository.saveCount, 0);
  });

  testWidgets('목록을 누르면 기존 값이 채워지고, 삭제하면 목록에서 사라진다', (tester) async {
    repository = FakeSubscriptionRepository([
      _sub(1, '넷플릭스', LocalDate(2026, 1, 15), 17000),
    ]);
    await startApp(tester);

    await tester.tap(find.text('넷플릭스'));
    await tester.pumpAndSettle();
    expect(find.text('구독 수정'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('edit_name')))
          .controller
          ?.text,
      '넷플릭스',
    );

    await tester.tap(find.byKey(const Key('edit_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_delete_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('등록된 구독이 없어요'), findsOneWidget);
  });

  testWidgets('외화 구독은 원화로 환산해 합계에 넣고 기준일을 보여 준다', (tester) async {
    repository = FakeSubscriptionRepository([
      _sub(1, '넷플릭스', LocalDate(2026, 1, 12), 17000),
      Subscription(
        id: 2,
        name: 'ChatGPT',
        price: const Money(2000, Currency.usd),
        billingCycle: BillingCycle.monthly,
        firstBillingDate: LocalDate(2026, 1, 20),
      ),
    ]);
    await startApp(tester);

    expect(find.text(r'매달 $20.00 · 약 28,000원'), findsOneWidget);
    expect(find.text('45,000원'), findsOneWidget);
    expect(find.textContaining('환율 3월 9일 (월) 기준'), findsOneWidget);
  });

  testWidgets('환율을 받지 못하면 외화는 합계에서 빼고 알린다', (tester) async {
    exchangeRates.rates = null;
    repository = FakeSubscriptionRepository([
      Subscription(
        id: 1,
        name: 'ChatGPT',
        price: const Money(2000, Currency.usd),
        billingCycle: BillingCycle.monthly,
        firstBillingDate: LocalDate(2026, 1, 20),
      ),
    ]);
    await startApp(tester);

    expect(find.text('0원'), findsOneWidget);
    expect(find.text('USD 환율 정보가 없어 합계에서 뺐어요'), findsOneWidget);
  });

  testWidgets('원화 구독뿐이면 환율을 요청하지 않는다', (tester) async {
    repository = FakeSubscriptionRepository([
      _sub(1, '넷플릭스', LocalDate(2026, 1, 12), 17000),
    ]);
    await startApp(tester);

    expect(find.text('넷플릭스'), findsOneWidget);
    expect(exchangeRates.calls, 0);
  });

  testWidgets('목록을 불러오지 못하면 에러 문구가 보인다', (tester) async {
    repository = FakeSubscriptionRepository()..failReads = true;
    await startApp(tester);

    expect(find.text('목록을 불러오지 못했어요'), findsOneWidget);
  });

  group('결제 알림', () {
    testWidgets('구독을 추가하면 알림이 예약된다', (tester) async {
      await startApp(tester);
      expect(scheduler.scheduled, isEmpty);
      expect(scheduler.permissionRequests, 0, reason: '빈 앱에서는 권한을 묻지 않는다');

      await tester.tap(find.text('구독 추가'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('edit_name')), '넷플릭스');
      await tester.enterText(find.byKey(const Key('edit_amount')), '17000');
      await tester.tap(find.byKey(const Key('edit_save')));
      await tester.pumpAndSettle();

      // 첫 결제일 = 오늘(3/10) → 다음 결제 4/10, 하루 전 9시
      expect(scheduler.scheduled.first.notifyAt, DateTime(2026, 4, 9, 9));
      expect(scheduler.scheduled.first.subscription.name, '넷플릭스');
      expect(scheduler.permissionRequests, 1);
    });

    testWidgets('설정에서 며칠 전을 바꾸면 다시 예약하고, 끄면 모두 지운다', (tester) async {
      repository = FakeSubscriptionRepository([
        _sub(1, '넷플릭스', LocalDate(2026, 1, 20), 17000), // 3/20
      ]);
      await startApp(tester);
      expect(scheduler.scheduled.first.notifyAt, DateTime(2026, 3, 19, 9));

      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();
      expect(find.text('오전 9:00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_days_3')));
      await tester.pumpAndSettle();
      expect(settings.current.daysBefore, 3);
      expect(scheduler.scheduled.first.notifyAt, DateTime(2026, 3, 17, 9));

      await tester.tap(find.byKey(const Key('settings_enabled')));
      await tester.pumpAndSettle();
      expect(settings.current.enabled, isFalse);
      expect(scheduler.scheduled, isEmpty);
      expect(
        find.byKey(const Key('settings_days_3')),
        findsNothing,
        reason: '꺼져 있으면 세부 설정을 숨긴다',
      );
    });

    testWidgets('알림 권한이 없으면 안내가 보이고, 허용하면 사라진다', (tester) async {
      scheduler = FakeNotificationScheduler(permitted: false);
      await startApp(tester);

      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();
      expect(find.text('알림 권한이 꺼져 있어요'), findsOneWidget);

      await tester.tap(find.text('허용'));
      await tester.pumpAndSettle();
      expect(find.text('알림 권한이 꺼져 있어요'), findsNothing);
    });

    testWidgets('설정 저장에 실패하면 안내가 보이고 값은 그대로', (tester) async {
      await startApp(tester);
      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();

      settings.failNextSave = true;
      await tester.tap(find.byKey(const Key('settings_days_7')));
      await tester.pumpAndSettle();

      expect(find.text('설정을 저장하지 못했어요'), findsOneWidget);
      expect(settings.current.daysBefore, 1);
    });
  });

  group('백업', () {
    testWidgets('내보내면 파일을 저장하고 개수를 알려 준다', (tester) async {
      repository = FakeSubscriptionRepository([
        _sub(1, '넷플릭스', LocalDate(2026, 1, 20), 17000),
      ]);
      await startApp(tester);
      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_export')));
      await tester.pumpAndSettle();

      expect(files.savedContent, '넷플릭스');
      expect(find.text('구독 1개를 내보냈어요'), findsOneWidget);
    });

    testWidgets('가져오기를 확인하면 홈 목록이 파일 내용으로 바뀐다', (tester) async {
      repository = FakeSubscriptionRepository([
        _sub(1, '넷플릭스', LocalDate(2026, 1, 20), 17000),
      ]);
      files.contentToOpen = '티빙,왓챠';
      await startApp(tester);
      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_import')));
      await tester.pumpAndSettle();
      expect(find.text('백업에서 가져올까요?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('backup_confirm')));
      await tester.pumpAndSettle();
      expect(find.text('구독 2개를 가져왔어요'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('넷플릭스'), findsNothing);
      expect(find.text('티빙'), findsOneWidget);
      expect(find.text('왓챠'), findsOneWidget);
    });

    testWidgets('가져오기 확인 창에서 취소하면 목록이 그대로', (tester) async {
      repository = FakeSubscriptionRepository([
        _sub(1, '넷플릭스', LocalDate(2026, 1, 20), 17000),
      ]);
      files.contentToOpen = '티빙';
      await startApp(tester);
      await tester.tap(find.byKey(const Key('home_settings')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('settings_import')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();

      expect(repository.items.single.name, '넷플릭스');
    });
  });

  group('통계', () {
    testWidgets('홈에서 통계로 가면 12개월 합계와 구독별 비중이 보인다', (tester) async {
      repository = FakeSubscriptionRepository([
        _sub(1, '넷플릭스', LocalDate(2026, 1, 12), 17000),
        _sub(2, '유튜브', LocalDate(2026, 1, 25), 14900),
      ]);
      await startApp(tester);

      await tester.tap(find.byKey(const Key('home_stats')));
      await tester.pumpAndSettle();

      expect(find.text('통계'), findsOneWidget);
      expect(find.text('382,800원'), findsOneWidget); // 31,900 × 12
      expect(find.text('한 달 평균 31,900원'), findsOneWidget);
      expect(find.byKey(const Key('stats_bar_2026-03')), findsOneWidget);
      expect(find.byKey(const Key('stats_bar_2027-02')), findsOneWidget);
      expect(find.text('월 17,000원'), findsOneWidget);
      expect(find.text('53%'), findsOneWidget); // 17,000 / 31,900
      expect(find.text('47%'), findsOneWidget);
    });

    testWidgets('구독이 없으면 안내 문구', (tester) async {
      await startApp(tester);

      await tester.tap(find.byKey(const Key('home_stats')));
      await tester.pumpAndSettle();

      expect(find.text('등록된 구독이 없어요'), findsOneWidget);
    });
  });
}

Subscription _sub(int id, String name, LocalDate first, int won) =>
    Subscription(
      id: id,
      name: name,
      price: Money.krw(won),
      billingCycle: BillingCycle.monthly,
      firstBillingDate: first,
    );
