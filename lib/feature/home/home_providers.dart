import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/feature/home/home_state.dart';

/// 저장된 구독 목록. 저장·삭제하면 새 목록이 자동으로 흘러나옵니다.
final subscriptionsProvider = StreamProvider.autoDispose<List<Subscription>>(
  (ref) => ref.watch(subscriptionRepositoryProvider).watchSubscriptions(),
);

/// 원화 환율. 실패하면 null (화면은 "환율 정보 없음"으로 표시)
final exchangeRatesProvider = FutureProvider.autoDispose<ExchangeRates?>((
  ref,
) async {
  final result = await ref.watch(exchangeRateRepositoryProvider).getLatest();
  return switch (result) {
    Success(:final data) => data,
    Failure() => null,
  };
});

/// 홈 화면 상태. 사용자 동작이 없어서 Notifier 없이 provider 조합으로 충분합니다.
/// 외화 구독이 있을 때만 환율을 요청합니다 (원화뿐이면 통신하지 않음).
final homeStateProvider = Provider.autoDispose<AsyncValue<HomeState>>((ref) {
  final today = ref.watch(clockProvider).today();
  return ref.watch(subscriptionsProvider).whenData((subscriptions) {
    final needsRates = subscriptions.any((s) => !s.price.isKrw);
    final rates = needsRates ? ref.watch(exchangeRatesProvider).value : null;
    return HomeState.from(subscriptions, today: today, rates: rates);
  });
});
