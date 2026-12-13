import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/data/repository/backup_repository_impl.dart';
import 'package:subday/data/repository/exchange_rate_repository_impl.dart';
import 'package:subday/data/repository/settings_repository_impl.dart';
import 'package:subday/data/repository/subscription_repository_impl.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/datasource_providers.dart';
import 'package:subday/domain/repository/backup_repository.dart';
import 'package:subday/domain/repository/exchange_rate_repository.dart';
import 'package:subday/domain/repository/settings_repository.dart';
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

/// 앱 전체에서 하나여야 합니다. 저장 후 새 값을 같은 인스턴스를 지켜보는 쪽에 흘려보내기 때문입니다.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(settingsLocalDataSourceProvider));
});

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepositoryImpl(
    ref.watch(subscriptionLocalDataSourceProvider),
    ref.watch(clockProvider),
  );
});
