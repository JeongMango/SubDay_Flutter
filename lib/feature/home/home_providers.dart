import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/shared_providers.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/feature/home/home_state.dart';

/// 홈 화면 상태. 사용자 동작이 없어서 Notifier 없이 provider 조합으로 충분합니다.
final homeStateProvider = Provider.autoDispose<AsyncValue<HomeState>>((ref) {
  final today = ref.watch(clockProvider).today();
  return ref.watch(subscriptionsProvider).whenData((subscriptions) {
    return HomeState.from(
      subscriptions,
      today: today,
      rates: ratesIfNeeded(ref, subscriptions),
    );
  });
});
