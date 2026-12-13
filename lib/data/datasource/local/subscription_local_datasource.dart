import 'package:drift/drift.dart';
import 'package:subday/core/database/app_database.dart';

/// 구독 테이블 읽기·쓰기. DB 모양(`SubscriptionRow`) 그대로 주고받고, 변환은 하지 않습니다.
abstract interface class SubscriptionLocalDataSource {
  /// id 순. 테이블이 바뀔 때마다 새 목록을 보냅니다.
  Stream<List<SubscriptionRow>> watchAll();

  Future<SubscriptionRow?> findById(int id);

  /// id가 없으면 추가, 있으면 덮어씀. 저장된 id를 돌려줍니다.
  Future<int> upsert(SubscriptionsCompanion row);

  Future<void> deleteById(int id);
}

class DriftSubscriptionLocalDataSource implements SubscriptionLocalDataSource {
  DriftSubscriptionLocalDataSource(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SubscriptionRow>> watchAll() {
    return (_db.select(
      _db.subscriptions,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
  }

  @override
  Future<SubscriptionRow?> findById(int id) {
    return (_db.select(
      _db.subscriptions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  @override
  Future<int> upsert(SubscriptionsCompanion row) {
    return _db.into(_db.subscriptions).insertOnConflictUpdate(row);
  }

  @override
  Future<void> deleteById(int id) async {
    await (_db.delete(_db.subscriptions)..where((t) => t.id.equals(id))).go();
  }
}
