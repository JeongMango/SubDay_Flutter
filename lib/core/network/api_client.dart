import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:subday/core/error/app_exception.dart';

/// HTTP 호출 공통 처리. Remote DataSource는 Dio 대신 이걸 씁니다.
///
/// - 응답 body를 `Map<String, Object?>`로 돌려줍니다 (모양 해석은 DTO의 `fromJson`이 맡음).
/// - Dio 예외를 [AppException]으로 바꾸는 곳은 여기 한 곳뿐입니다.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<Map<String, Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        path,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _fromDio(e);
    }
    return _asJsonMap(response.data);
  }

  static Map<String, Object?> _asJsonMap(Object? data) {
    final decoded = data is String ? _tryDecode(data) : data;
    if (decoded is Map<String, Object?>) return decoded;
    throw const AppException.parse(message: '응답이 JSON 객체가 아님');
  }

  static Object? _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      throw const AppException.parse(message: 'JSON 형식이 아님');
    }
  }

  static AppException _fromDio(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout ||
    DioExceptionType.connectionError => const AppException.network(),
    DioExceptionType.badResponse => AppException.server(
      statusCode: e.response?.statusCode ?? 0,
      message: e.message,
    ),
    DioExceptionType.badCertificate ||
    DioExceptionType.cancel ||
    DioExceptionType.unknown => AppException.unknown(
      message: e.message ?? e.type.name,
    ),
  };
}
