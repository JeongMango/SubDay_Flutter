import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/mapper/subscription_mapper.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/repository/subscription_repository.dart';

/// 구독 저장소 구현. DataSource를 부르고, DB 모양을 domain 모델로 바꾸고, 예외를 [Result]로 감쌉니다.
/// 예외는 여기서 멈춥니다. 화면 쪽(Notifier)에는 try-catch가 없어야 합니다.
class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl(this._local);

  final SubscriptionLocalDataSource _local;

  @override
  Stream<List<Subscription>> watchSubscriptions() {
    return _local
        .watchAll()
        .map((rows) => [for (final row in rows) row.toDomain()])
        .handleError((Object e) => throw toAppException(e));
  }

  @override
  Future<Result<Subscription?>> getSubscription(int id) =>
      guard(() async => (await _local.findById(id))?.toDomain());

  @override
  Future<Result<int>> saveSubscription(Subscription subscription) =>
      guard(() => _local.upsert(subscription.toCompanion()));

  @override
  Future<Result<void>> deleteSubscription(int id) =>
      guard(() => _local.deleteById(id));
}

/// 실행하고, 성공은 [Success], 예외는 [Failure]로 바꿉니다.
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Result.success(await action());
  } on Object catch (e) {
    return Result.failure(toAppException(e));
  }
}

/// 바깥 예외를 [AppException]으로. 이미 [AppException]이면 그대로.
AppException toAppException(Object error) => switch (error) {
  AppException() => error,
  _ => AppException.database(message: error.toString()),
};
