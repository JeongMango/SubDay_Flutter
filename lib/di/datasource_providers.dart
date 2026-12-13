import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/di/core_providers.dart';

final subscriptionLocalDataSourceProvider =
    Provider<SubscriptionLocalDataSource>((ref) {
      return DriftSubscriptionLocalDataSource(ref.watch(appDatabaseProvider));
    });
