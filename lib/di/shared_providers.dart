import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/subscription.dart';

// 여러 화면(홈, 통계)이 같이 보는 데이터. feature끼리는 서로 import하지 않으므로 여기에 둡니다.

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

/// 외화 구독이 있을 때만 환율을 요청합니다 (원화뿐이면 통신하지 않음, decisions 24).
ExchangeRates? ratesIfNeeded(Ref ref, List<Subscription> subscriptions) {
  final needsRates = subscriptions.any((s) => !s.price.isKrw);
  return needsRates ? ref.watch(exchangeRatesProvider).value : null;
}
