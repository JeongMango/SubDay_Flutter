import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/edit/edit_notifier.dart';
import 'package:subday/feature/edit/edit_state.dart';

import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/fixed_clock.dart';

void main() {
  late FakeSubscriptionRepository repository;

  ProviderContainer container() => ProviderContainer.test(
    overrides: [
      subscriptionRepositoryProvider.overrideWithValue(repository),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 10, 14))),
    ],
  );

  setUp(() => repository = FakeSubscriptionRepository([_netflix]));

  group('새 구독', () {
    test('처음 상태는 빈 입력, 첫 결제일은 오늘', () {
      final state = container().read(editNotifierProvider(0));

      expect(state.isNew, isTrue);
      expect(state.name, '');
      expect(state.firstBillingDate, LocalDate(2026, 3, 10));
    });

    test('이름이 비어 있으면 저장하지 않고 에러 상태가 된다', () async {
      final c = container();
      final notifier = c.read(editNotifierProvider(0).notifier)
        ..onAmountChanged('9000');

      await notifier.onSaveTap();

      expect(c.read(editNotifierProvider(0)).error, isA<EmptyNameError>());
      expect(repository.saveCount, 0);
    });

    test('입력을 고치면 에러가 사라진다', () async {
      final c = container();
      final notifier = c.read(editNotifierProvider(0).notifier);
      await notifier.onSaveTap();

      notifier.onNameChanged('멜론');

      expect(c.read(editNotifierProvider(0)).error, isNull);
    });

    test('올바르게 입력하면 저장하고 isDone이 된다', () async {
      final c = container();
      final notifier = c.read(editNotifierProvider(0).notifier)
        ..onNameChanged('ChatGPT')
        ..onAmountChanged('20')
        ..onCurrencyChanged(Currency.usd)
        ..onCycleChanged(BillingCycle.monthly);

      await notifier.onSaveTap();

      expect(c.read(editNotifierProvider(0)).isDone, isTrue);
      final saved = repository.items.firstWhere((s) => s.name == 'ChatGPT');
      expect(saved.price, const Money(2000, Currency.usd));
      expect(saved.firstBillingDate, LocalDate(2026, 3, 10));
    });

    test('저장이 실패하면 saveFailed, 입력값은 그대로', () async {
      repository.failNextWrite = true;
      final c = container();
      final notifier = c.read(editNotifierProvider(0).notifier)
        ..onNameChanged('멜론')
        ..onAmountChanged('10900');

      await notifier.onSaveTap();

      final state = c.read(editNotifierProvider(0));
      expect(state.error, isA<SaveFailedError>());
      expect(state.isSaving, isFalse);
      expect(state.isDone, isFalse);
      expect(state.name, '멜론');
    });
  });

  group('기존 구독 수정', () {
    Future<EditState> loaded(ProviderContainer c, int id) async {
      c.listen(editNotifierProvider(id), (_, _) {}); // autoDispose 유지
      await pumpEventQueue();
      return c.read(editNotifierProvider(id));
    }

    test('처음에는 로딩, 불러오면 입력칸 값이 채워진다', () async {
      final c = container();
      expect(c.read(editNotifierProvider(1)).isLoading, isTrue);

      final state = await loaded(c, 1);

      expect(state.isLoading, isFalse);
      expect(state.name, '넷플릭스');
      expect(state.amountText, '17000');
      expect(state.firstBillingDate, LocalDate(2026, 1, 15));
    });

    test('없는 구독이면 notFound', () async {
      final state = await loaded(container(), 99);
      expect(state.error, isA<NotFoundError>());
    });

    test('불러오기가 실패하면 loadFailed', () async {
      repository.failReads = true;
      final state = await loaded(container(), 1);
      expect(state.error, isA<LoadFailedError>());
    });

    test('수정해서 저장하면 같은 id로 덮어쓴다', () async {
      final c = container();
      await loaded(c, 1);

      await (c.read(
        editNotifierProvider(1).notifier,
      )..onNameChanged('넷플릭스 프리미엄')).onSaveTap();

      expect(repository.items, hasLength(1));
      expect(repository.items.single.id, 1);
      expect(repository.items.single.name, '넷플릭스 프리미엄');
    });

    test('삭제하면 목록에서 빠지고 isDone이 된다', () async {
      final c = container();
      await loaded(c, 1);

      await c.read(editNotifierProvider(1).notifier).onDeleteTap();

      expect(repository.items, isEmpty);
      expect(c.read(editNotifierProvider(1)).isDone, isTrue);
    });
  });
}

final _netflix = Subscription(
  id: 1,
  name: '넷플릭스',
  price: Money.krw(17000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: LocalDate(2026, 1, 15),
);
