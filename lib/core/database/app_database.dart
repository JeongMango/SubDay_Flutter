import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:subday/core/database/tables/subscriptions_table.dart';

part 'app_database.g.dart';

/// 앱 DB. 테이블을 추가·변경하면 [schemaVersion]을 올리고 [migration]에 단계를 추가합니다.
/// (docs/guides/checklists.md "새 DB 테이블·컬럼 추가")
@DriftDatabase(tables: [Subscriptions])
class AppDatabase extends _$AppDatabase {
  /// 테스트에서는 `AppDatabase(NativeDatabase.memory())`로 메모리 DB를 씁니다.
  AppDatabase(super.executor);

  /// 앱에서 쓰는 실제 파일 DB
  AppDatabase.defaults() : super(driftDatabase(name: 'subday'));

  @override
  int get schemaVersion => 1;
}
