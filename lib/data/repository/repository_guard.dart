import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';

/// 실행하고, 성공은 [Success], 예외는 [Failure]로 바꿉니다.
/// [otherwise]: [AppException]이 아닌 예외(SqliteException 등)를 어떤 종류로 볼지 Repository가 정합니다.
Future<Result<T>> guard<T>(
  Future<T> Function() action, {
  required AppException Function(Object error) otherwise,
}) async {
  try {
    return Result.success(await action());
  } on Object catch (e) {
    return Result.failure(toAppException(e, otherwise: otherwise));
  }
}

/// 이미 [AppException]이면 그대로, 아니면 [otherwise]로 바꿉니다.
AppException toAppException(
  Object error, {
  required AppException Function(Object error) otherwise,
}) => error is AppException ? error : otherwise(error);
