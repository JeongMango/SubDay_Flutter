import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';

import '../../support/stream_recorder.dart';
import '../../support/test_database.dart';

void main() {
  late DriftSubscriptionLocalDataSource dataSource;

  setUp(() {
    dataSource = DriftSubscriptionLocalDataSource(openTestDatabase());
  });

  test('추가하면 새 id를 돌려주고 다시 조회된다', () async {
    final id = await dataSource.upsert(_row('넷플릭스'));

    final found = await dataSource.findById(id);
    expect(found?.name, '넷플릭스');
    expect(found?.memo, '', reason: 'memo 기본값');
  });

  test('같은 id로 저장하면 덮어쓴다', () async {
    final id = await dataSource.upsert(_row('넷플릭스'));

    await dataSource.upsert(_row('넷플릭스 프리미엄', id: id));

    expect((await dataSource.findById(id))?.name, '넷플릭스 프리미엄');
    expect(await dataSource.watchAll().first, hasLength(1));
  });

  test('삭제하면 조회되지 않는다', () async {
    final id = await dataSource.upsert(_row('넷플릭스'));

    await dataSource.deleteById(id);

    expect(await dataSource.findById(id), isNull);
  });

  test('watchAll은 저장·삭제할 때마다 새 목록을 보낸다 (id 순)', () async {
    final recorder = StreamRecorder(
      dataSource.watchAll().map((rows) => rows.map((r) => r.name).toList()),
    );
    await recorder.settle();

    final first = await dataSource.upsert(_row('넷플릭스'));
    await recorder.settle();
    await dataSource.upsert(_row('유튜브'));
    await recorder.settle();
    await dataSource.deleteById(first);
    await recorder.settle();

    expect(recorder.values, [
      <String>[],
      ['넷플릭스'],
      ['넷플릭스', '유튜브'],
      ['유튜브'],
    ]);
  });
}

SubscriptionsCompanion _row(String name, {int? id}) => SubscriptionsCompanion(
  id: id == null ? const Value.absent() : Value(id),
  name: Value(name),
  amountMinor: const Value(17000),
  currencyCode: const Value('KRW'),
  billingCycle: const Value('monthly'),
  firstBillingDate: const Value('2026-01-15'),
);
