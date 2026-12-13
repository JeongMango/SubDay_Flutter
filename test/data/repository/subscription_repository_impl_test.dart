import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/repository/subscription_repository_impl.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

import '../../support/stream_recorder.dart';
import '../../support/test_database.dart';

void main() {
  group('메모리 DB와 함께', () {
    late SubscriptionRepositoryImpl repository;

    setUp(() {
      repository = SubscriptionRepositoryImpl(
        DriftSubscriptionLocalDataSource(openTestDatabase()),
      );
    });

    test('저장한 구독이 domain 모델 그대로 다시 나온다', () async {
      final saved = await repository.saveSubscription(_netflix);
      final id = (saved as Success<int>).data;

      final loaded = await repository.getSubscription(id);

      expect(loaded, Result<Subscription?>.success(_netflix.copyWith(id: id)));
    });

    test('없는 id는 Success(null)', () async {
      expect(
        await repository.getSubscription(99),
        const Result<Subscription?>.success(null),
      );
    });

    test('저장·삭제하면 watchSubscriptions가 새 목록을 보낸다', () async {
      final recorder = StreamRecorder(
        repository.watchSubscriptions().map(
          (list) => list.map((s) => s.name).toList(),
        ),
      );
      await recorder.settle();

      final saved = await repository.saveSubscription(_netflix);
      await recorder.settle();
      await repository.deleteSubscription((saved as Success<int>).data);
      await recorder.settle();

      expect(recorder.values, [
        <String>[],
        ['넷플릭스'],
        <String>[],
      ]);
    });
  });

  group('DataSource가 실패하면', () {
    final repository = SubscriptionRepositoryImpl(_FailingDataSource());

    test('저장은 DatabaseException을 담은 Failure', () async {
      final result = await repository.saveSubscription(_netflix);

      expect(result, isA<Failure<int>>());
      expect((result as Failure<int>).error, isA<DatabaseException>());
    });

    test('목록 Stream은 AppException을 에러로 보낸다', () {
      expect(
        repository.watchSubscriptions(),
        emitsError(isA<DatabaseException>()),
      );
    });
  });
}

final _netflix = Subscription(
  id: 0,
  name: '넷플릭스',
  price: Money.krw(17000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: LocalDate(2026, 1, 15),
);

/// 모든 동작이 실패하는 가짜 DataSource
class _FailingDataSource implements SubscriptionLocalDataSource {
  @override
  Stream<List<SubscriptionRow>> watchAll() =>
      Stream.error(StateError('디스크 오류'));

  @override
  Future<SubscriptionRow?> findById(int id) => throw StateError('디스크 오류');

  @override
  Future<int> upsert(SubscriptionsCompanion row) => throw StateError('디스크 오류');

  @override
  Future<void> deleteById(int id) => throw StateError('디스크 오류');

  @override
  Future<List<SubscriptionRow>> findAll() => throw StateError('디스크 오류');

  @override
  Future<void> replaceAll(List<SubscriptionsCompanion> rows) =>
      throw StateError('디스크 오류');
}
