import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_exception.freezed.dart';

/// 앱 전체에서 쓰는 오류 종류.
/// 바깥 라이브러리의 예외(DioException, SqliteException 등)는 data 계층에서 이걸로 바꿉니다.
/// 화면은 `switch`로 종류마다 문구를 고릅니다.
@freezed
sealed class AppException with _$AppException implements Exception {
  /// 인터넷 연결 없음, 시간 초과
  const factory AppException.network() = NetworkException;

  /// 서버가 실패 응답을 줌
  const factory AppException.server({
    required int statusCode,
    String? message,
  }) = ServerException;

  /// 받은 데이터(JSON, DB 값)의 모양이 예상과 다름
  const factory AppException.parse({required String message}) = ParseException;

  /// 로컬 DB 읽기·쓰기 실패
  const factory AppException.database({required String message}) =
      DatabaseException;

  /// 그 밖의 예상하지 못한 오류
  const factory AppException.unknown({required String message}) =
      UnknownException;
}
