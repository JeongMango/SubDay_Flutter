import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/time/local_date.dart';

part 'edit_state.freezed.dart';

/// 등록·수정 화면 상태.
/// 입력값은 글자 그대로 두고(숫자로 바꾸다 실패해도 입력이 사라지지 않게), 저장할 때 검증합니다.
@freezed
abstract class EditState with _$EditState {
  const factory EditState({
    /// 0이면 새 구독
    required int id,
    required LocalDate firstBillingDate,
    @Default('') String name,
    @Default('') String amountText,
    @Default(Currency.krw) Currency currency,
    @Default(BillingCycle.monthly) BillingCycle billingCycle,
    LocalDate? freeTrialEndDate,
    @Default('') String memo,

    /// 수정 화면에서 기존 값을 불러오는 중
    @Default(false) bool isLoading,
    @Default(false) bool isSaving,

    /// true가 되면 화면이 뒤로 갑니다 (저장·삭제 완료)
    @Default(false) bool isDone,
    EditError? error,
  }) = _EditState;

  const EditState._();

  bool get isNew => id == 0;
}

/// 화면에 알려 줄 문제. 문구는 화면이 종류마다 고릅니다.
@freezed
sealed class EditError with _$EditError {
  const factory EditError.emptyName() = EmptyNameError;
  const factory EditError.invalidAmount() = InvalidAmountError;

  /// 무료 체험 종료일이 첫 결제일보다 앞섬
  const factory EditError.trialBeforeFirstBilling() =
      TrialBeforeFirstBillingError;

  /// 수정하려던 구독이 없음 (이미 삭제됨)
  const factory EditError.notFound() = NotFoundError;
  const factory EditError.loadFailed(AppException cause) = LoadFailedError;
  const factory EditError.saveFailed(AppException cause) = SaveFailedError;
}
