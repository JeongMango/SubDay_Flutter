import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Dio 설정은 여기 한 곳에서만 합니다.
/// 로딩 표시는 인터셉터가 아니라 화면 상태가 맡습니다 (docs/guides/01-core-network.md 3장).
abstract final class DioFactory {
  static const exchangeRateBaseUrl = 'https://open.er-api.com';

  static Dio create({required String baseUrl}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        responseType: ResponseType.json,
      ),
    );
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          responseBody: false,
          logPrint: (line) => debugPrint(line.toString()),
        ),
      );
    }
    return dio;
  }
}
