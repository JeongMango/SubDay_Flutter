import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/shared_providers.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/feature/stats/stats_state.dart';

/// 통계 화면 상태. 홈과 같은 데이터(구독, 환율)를 다른 모양으로 계산합니다.
final statsStateProvider = Provider.autoDispose<AsyncValue<StatsState>>((ref) {
  final today = ref.watch(clockProvider).today();
  return ref.watch(subscriptionsProvider).whenData((subscriptions) {
    return StatsState.from(
      subscriptions,
      today: today,
      rates: ratesIfNeeded(ref, subscriptions),
    );
  });
});
