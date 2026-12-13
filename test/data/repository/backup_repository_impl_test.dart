// 백업·복원: 실제 Drift(메모리 DB)로 "내보낸 파일을 가져오면 똑같이 복원되는지" 확인합니다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/mapper/subscription_mapper.dart';
import 'package:subday/data/repository/backup_repository_impl.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/repository/backup_repository.dart';
import 'package:subday/domain/time/local_date.dart';

import '../../fakes/fixed_clock.dart';
import '../../support/fixtures.dart';
import '../../support/test_database.dart';

void main() {
  final clock = FixedClock(DateTime(2026, 12, 14, 10, 30));

  late DriftSubscriptionLocalDataSource local;
  late BackupRepositoryImpl repository;

  setUp(() {
    local = DriftSubscriptionLocalDataSource(openTestDatabase());
    repository = BackupRepositoryImpl(local, clock);
  });

  Future<void> insert(List<Subscription> subscriptions) async {
    for (final s in subscriptions) {
      await local.upsert(s.toCompanion());
    }
  }

  /// id만 빼고 비교 (가져오면 id는 새로 정해짐)
  Future<List<Subscription>> stored(
    SubscriptionLocalDataSource source,
  ) async => [
    for (final row in await source.findAll()) row.toDomain().copyWith(id: 0),
  ];

  test('내보낸 파일을 다른 기기(빈 DB)에 가져오면 모든 값이 똑같다', () async {
    await insert(_samples);
    final exported = (await repository.export()) as Success<BackupExport>;

    final otherDevice = DriftSubscriptionLocalDataSource(openTestDatabase());
    final restored = await BackupRepositoryImpl(
      otherDevice,
      clock,
    ).restore(exported.data.content);

    expect(restored, const Result<int>.success(3));
    expect(await stored(otherDevice), await stored(local));
    expect(await stored(otherDevice), [
      for (final s in _samples) s.copyWith(id: 0),
    ]);
  });

  test('파일 이름에 날짜, 개수, 사람이 읽을 수 있는 JSON', () async {
    await insert(_samples);

    final exported = (await repository.export()) as Success<BackupExport>;

    expect(exported.data.fileName, 'subday-backup-2026-12-14.json');
    expect(exported.data.count, 3);
    expect(exported.data.content, contains('\n  "format_version": 1'));
    final json = jsonDecode(exported.data.content) as Map<String, Object?>;
    expect(json['exported_at'], '2026-12-14T10:30:00.000');
    expect(
      (json['subscriptions']! as List<Object?>).first,
      containsPair('first_billing_date', '2026-01-31'),
    );
  });

  test('가져오면 지금 목록은 지워지고 파일 내용으로 바뀐다', () async {
    await insert([_samples.first.copyWith(name: '지워질 구독')]);

    final result = await repository.restore(fixtureText('backup_v1.json'));

    expect(result, const Result<int>.success(3));
    expect((await stored(local)).map((s) => s.name), [
      '넷플릭스',
      'ChatGPT',
      'iCloud',
    ]);
  });

  test('v1 파일 모양은 앞으로도 읽을 수 있다 (fixture로 고정)', () async {
    await repository.restore(fixtureText('backup_v1.json'));

    final restored = await stored(local);
    expect(restored[0].memo, '가족 공유');
    expect(restored[1].price, const Money(2000, Currency.usd));
    expect(restored[1].memo, '', reason: 'memo 키가 없으면 빈 글자');
    expect(restored[2].billingCycle, BillingCycle.yearly);
    expect(restored[2].freeTrialEndDate, LocalDate(2026, 4, 1));
  });

  group('잘못된 파일이면 아무것도 바꾸지 않는다', () {
    setUp(() => insert(_samples));

    Future<void> expectParseFailureAndUnchanged(String content) async {
      final before = await stored(local);

      final result = await repository.restore(content);

      expect(
        result,
        isA<Failure<int>>().having(
          (f) => f.error,
          'error',
          isA<ParseException>(),
        ),
      );
      expect(await stored(local), before);
    }

    test('JSON이 아님', () => expectParseFailureAndUnchanged('hello'));

    test('다른 앱의 JSON (키가 없음)', () {
      return expectParseFailureAndUnchanged('{"items": []}');
    });

    test('더 새로운 앱이 만든 파일 (format_version 2)', () {
      final json = fixtureJson('backup_v1.json')..['format_version'] = 2;
      return expectParseFailureAndUnchanged(jsonEncode(json));
    });

    test('구독 하나에 모르는 통화가 있으면 나머지도 가져오지 않는다', () {
      final json = fixtureJson('backup_v1.json');
      final subs = json['subscriptions']! as List<Object?>;
      (subs.last! as Map<String, Object?>)['currency'] = 'BTC';
      return expectParseFailureAndUnchanged(jsonEncode(json));
    });
  });

  test('빈 목록도 내보내고 가져올 수 있다', () async {
    final exported = (await repository.export()) as Success<BackupExport>;
    await insert(_samples);

    final result = await repository.restore(exported.data.content);

    expect(result, const Result<int>.success(0));
    expect(await local.findAll(), isEmpty);
  });

  test('DB에 쓰다 실패하면 Failure(database)', () async {
    final failing = BackupRepositoryImpl(
      _WriteFailingDataSource(openTestDatabase()),
      clock,
    );

    final result = await failing.restore(fixtureText('backup_v1.json'));

    expect(
      result,
      isA<Failure<int>>().having(
        (f) => f.error,
        'error',
        isA<DatabaseException>(),
      ),
    );
  });
}

final _samples = [
  Subscription(
    id: 1,
    name: '넷플릭스',
    price: Money.krw(17000),
    billingCycle: BillingCycle.monthly,
    firstBillingDate: LocalDate(2026, 1, 31),
    memo: '가족 공유',
  ),
  Subscription(
    id: 2,
    name: 'ChatGPT',
    price: const Money(2000, Currency.usd),
    billingCycle: BillingCycle.monthly,
    firstBillingDate: LocalDate(2026, 2, 14),
  ),
  Subscription(
    id: 5,
    name: '헬스장',
    price: Money.krw(50000),
    billingCycle: BillingCycle.weekly,
    firstBillingDate: LocalDate(2026, 3, 2),
    freeTrialEndDate: LocalDate(2026, 3, 9),
  ),
];

/// 읽기는 되고 쓰기만 실패하는 DataSource (디스크 가득 참 흉내)
class _WriteFailingDataSource extends DriftSubscriptionLocalDataSource {
  _WriteFailingDataSource(super.db);

  @override
  Future<void> replaceAll(List<SubscriptionsCompanion> rows) =>
      Future.error(StateError('디스크 가득 참'));
}
