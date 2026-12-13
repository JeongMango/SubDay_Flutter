import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/core/file/text_file_gateway.dart';
import 'package:subday/core/network/api_client.dart';
import 'package:subday/core/network/dio_factory.dart';
import 'package:subday/domain/time/clock.dart';

/// 앱 DB 하나. 앱이 끝나면 닫습니다. 테스트에서는 메모리 DB로 override합니다.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

/// 지금 시각. 테스트에서는 날짜를 고정한 Clock으로 override합니다.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Riverpod 3의 자동 재시도를 끕니다. (`ProviderScope(retry: noRetry)`)
/// DB 오류는 다시 해도 대개 같고, 통신 실패는 Repository가 캐시로 대신하므로
/// 화면이 모르게 재시도가 반복되는 것보다 바로 에러를 보여 주는 쪽을 고릅니다.
Duration? noRetry(int retryCount, Object error) => null;

/// 기기 키-값 저장소 (안드로이드에서는 DataStore 사용). 테스트에서는 메모리 저장소로 바꿉니다.
final sharedPreferencesProvider = Provider<SharedPreferencesAsync>(
  (ref) => SharedPreferencesAsync(),
);

/// 환율 API용 HTTP 클라이언트
final exchangeRateApiClientProvider = Provider<ApiClient>((ref) {
  final dio = DioFactory.create(baseUrl: DioFactory.exchangeRateBaseUrl);
  ref.onDispose(dio.close);
  return ApiClient(dio);
});

/// 파일 저장·열기 창. 테스트에서는 가짜로 바꿉니다.
final textFileGatewayProvider = Provider<TextFileGateway>(
  (ref) => const FilePickerTextFileGateway(),
);
