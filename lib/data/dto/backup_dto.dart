import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_dto.freezed.dart';
part 'backup_dto.g.dart';

/// 백업 파일 모양. 한 번 내보낸 파일은 앱이 업데이트돼도 가져올 수 있어야 하므로,
/// 키 이름을 바꾸지 않고 바꿔야 하면 [formatVersion]을 올립니다.
/// (`test/fixtures/backup_v1.json`이 v1 모양을 고정)
@freezed
abstract class BackupDto with _$BackupDto {
  const factory BackupDto({
    @JsonKey(name: 'format_version') required int formatVersion,

    /// ISO 8601. 사람이 파일을 열어 볼 때 참고용
    @JsonKey(name: 'exported_at') required String exportedAt,
    required List<BackupSubscriptionDto> subscriptions,
  }) = _BackupDto;

  factory BackupDto.fromJson(Map<String, Object?> json) =>
      _$BackupDtoFromJson(json);
}

/// 백업 파일의 구독 한 건. DB id는 넣지 않습니다 (가져올 때 새로 정함).
@freezed
abstract class BackupSubscriptionDto with _$BackupSubscriptionDto {
  const factory BackupSubscriptionDto({
    required String name,
    @JsonKey(name: 'amount_minor') required int amountMinor,

    /// KRW, USD 같은 ISO 코드
    required String currency,

    /// weekly / monthly / yearly
    @JsonKey(name: 'billing_cycle') required String billingCycle,
    @JsonKey(name: 'first_billing_date') required String firstBillingDate,
    @JsonKey(name: 'free_trial_end_date') String? freeTrialEndDate,
    @Default('') String memo,
  }) = _BackupSubscriptionDto;

  factory BackupSubscriptionDto.fromJson(Map<String, Object?> json) =>
      _$BackupSubscriptionDtoFromJson(json);
}
