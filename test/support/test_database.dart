import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/database/app_database.dart';

/// 테스트마다 새 메모리 DB. 테스트가 끝나면 닫습니다.
AppDatabase openTestDatabase() {
  // 같은 테스트에서 DB를 여러 번 열 때 나오는 경고를 끔 (테스트마다 새 DB를 쓰므로 의도한 것)
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}
