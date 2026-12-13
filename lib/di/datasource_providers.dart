import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/data/datasource/local/exchange_rate_local_datasource.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/datasource/remote/exchange_rate_remote_datasource.dart';
import 'package:subday/di/core_providers.dart';

final subscriptionLocalDataSourceProvider =
    Provider<SubscriptionLocalDataSource>((ref) {
      return DriftSubscriptionLocalDataSource(ref.watch(appDatabaseProvider));
    });

final exchangeRateRemoteDataSourceProvider =
    Provider<ExchangeRateRemoteDataSource>((ref) {
      return ExchangeRateRemoteDataSourceImpl(
        ref.watch(exchangeRateApiClientProvider),
      );
    });

final exchangeRateLocalDataSourceProvider =
    Provider<ExchangeRateLocalDataSource>((ref) {
      return PrefsExchangeRateLocalDataSource(
        ref.watch(sharedPreferencesProvider),
      );
    });
