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

  /// 지금 있는 행 전체 (id 순)
  Future<List<SubscriptionRow>> findAll();

  /// 모든 행을 지우고 [rows]로 바꿉니다. 한 트랜잭션이라 중간에 실패하면 원래대로 남습니다.
  Future<void> replaceAll(List<SubscriptionsCompanion> rows);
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

  @override
  Future<List<SubscriptionRow>> findAll() {
    return (_db.select(
      _db.subscriptions,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  @override
  Future<void> replaceAll(List<SubscriptionsCompanion> rows) {
    return _db.transaction(() async {
      await _db.delete(_db.subscriptions).go();
      await _db.batch((batch) => batch.insertAll(_db.subscriptions, rows));
    });
  }
}
