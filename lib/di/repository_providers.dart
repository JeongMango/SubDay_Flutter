import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/data/repository/exchange_rate_repository_impl.dart';
import 'package:subday/data/repository/subscription_repository_impl.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/datasource_providers.dart';
import 'package:subday/domain/repository/exchange_rate_repository.dart';
import 'package:subday/domain/repository/subscription_repository.dart';

/// 화면은 이 파일만 import합니다. 타입은 인터페이스, 값은 구현.
/// (안드로이드 버전의 Hilt DataModule 역할)
final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepositoryImpl(
    ref.watch(subscriptionLocalDataSourceProvider),
  );
});

final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) {
  return ExchangeRateRepositoryImpl(
    ref.watch(exchangeRateRemoteDataSourceProvider),
    ref.watch(exchangeRateLocalDataSourceProvider),
    ref.watch(clockProvider),
  );
});
