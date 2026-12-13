import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/feature/home/home_state.dart';

/// 홈 화면 상태. 구독이 저장·삭제되면 새 값이 자동으로 흘러나옵니다.
/// 사용자 동작(버튼으로 상태 바꾸기)이 없어서 Notifier 없이 StreamProvider로 충분합니다.
final homeStateProvider = StreamProvider.autoDispose<HomeState>((ref) {
  final today = ref.watch(clockProvider).today();
  return ref
      .watch(subscriptionRepositoryProvider)
      .watchSubscriptions()
      .map((subscriptions) => HomeState.from(subscriptions, today: today));
});
