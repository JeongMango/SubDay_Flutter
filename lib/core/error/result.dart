import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/core/error/app_exception.dart';

part 'result.freezed.dart';

/// Repository가 한 번 조회·저장한 결과. 예외를 던지는 대신 성공과 실패를 값으로 돌려줍니다.
/// 쓰는 쪽은 `switch`로 나눕니다:
/// ```dart
/// switch (result) {
///   Success(:final data) => ...,
///   Failure(:final error) => ...,
/// }
/// ```
@freezed
sealed class Result<T> with _$Result<T> {
  const factory Result.success(T data) = Success<T>;
  const factory Result.failure(AppException error) = Failure<T>;
}
