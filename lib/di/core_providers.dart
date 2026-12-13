import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/domain/time/clock.dart';

/// 앱 DB 하나. 앱이 끝나면 닫습니다. 테스트에서는 메모리 DB로 override합니다.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

/// 지금 시각. 테스트에서는 날짜를 고정한 Clock으로 override합니다.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
