import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/time/local_date.dart';

part 'subscription.freezed.dart';

/// 구독 하나. 화면, 계산, DB가 모두 이 모양으로 주고받습니다.
/// DB 모양(Drift row)이나 백업 JSON 모양과는 따로입니다 (data/mapper에서 변환).
@freezed
abstract class Subscription with _$Subscription {
  const factory Subscription({
    /// 아직 저장하지 않은 새 구독은 0
    required int id,
    required String name,
    required Money price,
    required BillingCycle billingCycle,
    required LocalDate firstBillingDate,

    /// 무료 체험 종료일. 있으면 이 날이 첫 결제일이 됩니다.
    LocalDate? freeTrialEndDate,
    @Default('') String memo,
  }) = _Subscription;

  const Subscription._();

  /// 회차 계산의 기준일
  LocalDate get anchorDate => freeTrialEndDate ?? firstBillingDate;
}
