import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/time/clock.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/edit/edit_state.dart';
import 'package:subday/feature/edit/edit_validator.dart';

/// 등록·수정 화면의 판단을 맡습니다. 화면은 값을 보여 주고 사용자 동작을 여기로 알리기만 합니다.
/// 예외 처리는 Repository가 끝냈으므로 여기에는 try-catch가 없습니다.
class EditNotifier extends Notifier<EditState> {
  EditNotifier(this.subscriptionId);

  /// 0이면 새 구독
  final int subscriptionId;

  @override
  EditState build() {
    final today = ref.read(clockProvider).today();
    if (subscriptionId == 0) {
      return EditState(id: 0, firstBillingDate: today);
    }
    Future.microtask(_load);
    return EditState(
      id: subscriptionId,
      firstBillingDate: today,
      isLoading: true,
    );
  }

  Future<void> _load() async {
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .getSubscription(subscriptionId);
    if (!ref.mounted) return; // 기다리는 사이 화면이 닫힘

    state = switch (result) {
      Success(data: final subscription?) => state.copyWith(
        isLoading: false,
        name: subscription.name,
        amountText: EditValidator.amountText(subscription.price),
        currency: subscription.price.currency,
        billingCycle: subscription.billingCycle,
        firstBillingDate: subscription.firstBillingDate,
        freeTrialEndDate: subscription.freeTrialEndDate,
        memo: subscription.memo,
      ),
      Success(data: null) => state.copyWith(
        isLoading: false,
        error: const EditError.notFound(),
      ),
      Failure(:final error) => state.copyWith(
        isLoading: false,
        error: EditError.loadFailed(error),
      ),
    };
  }

  void onNameChanged(String value) =>
      state = state.copyWith(name: value, error: null);

  void onAmountChanged(String value) =>
      state = state.copyWith(amountText: value, error: null);

  void onCurrencyChanged(Currency value) =>
      state = state.copyWith(currency: value, error: null);

  void onCycleChanged(BillingCycle value) =>
      state = state.copyWith(billingCycle: value);

  void onFirstBillingDateChanged(LocalDate value) =>
      state = state.copyWith(firstBillingDate: value, error: null);

  /// null이면 무료 체험 없음
  void onFreeTrialEndChanged(LocalDate? value) =>
      state = state.copyWith(freeTrialEndDate: value, error: null);

  void onMemoChanged(String value) => state = state.copyWith(memo: value);

  Future<void> onSaveTap() async {
    if (state.isSaving) return; // 두 번 누름 방지
    final (:subscription, :error) = EditValidator.validate(state);
    if (subscription == null) {
      state = state.copyWith(error: error);
      return;
    }

    state = state.copyWith(isSaving: true, error: null);
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .saveSubscription(subscription);
    if (!ref.mounted) return;

    state = switch (result) {
      Success() => state.copyWith(isSaving: false, isDone: true),
      Failure(:final error) => state.copyWith(
        isSaving: false,
        error: EditError.saveFailed(error),
      ),
    };
  }

  Future<void> onDeleteTap() async {
    if (state.isNew || state.isSaving) return;
    state = state.copyWith(isSaving: true, error: null);
    final result = await ref
        .read(subscriptionRepositoryProvider)
        .deleteSubscription(state.id);
    if (!ref.mounted) return;

    state = switch (result) {
      Success() => state.copyWith(isSaving: false, isDone: true),
      Failure(:final error) => state.copyWith(
        isSaving: false,
        error: EditError.saveFailed(error),
      ),
    };
  }
}

/// 화면을 닫으면 상태도 버립니다 (autoDispose). 구독 id마다 따로 (family).
final editNotifierProvider = NotifierProvider.autoDispose
    .family<EditNotifier, EditState, int>(EditNotifier.new);
