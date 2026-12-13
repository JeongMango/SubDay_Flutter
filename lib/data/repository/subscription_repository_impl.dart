import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/mapper/subscription_mapper.dart';
import 'package:subday/data/repository/repository_guard.dart';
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
        .handleError(
          (Object e) => throw toAppException(e, otherwise: _database),
        );
  }

  @override
  Future<Result<Subscription?>> getSubscription(int id) => guard(
    () async => (await _local.findById(id))?.toDomain(),
    otherwise: _database,
  );

  @override
  Future<Result<int>> saveSubscription(Subscription subscription) => guard(
    () => _local.upsert(subscription.toCompanion()),
    otherwise: _database,
  );

  @override
  Future<Result<void>> deleteSubscription(int id) =>
      guard(() => _local.deleteById(id), otherwise: _database);
}

AppException _database(Object e) =>
    AppException.database(message: e.toString());
