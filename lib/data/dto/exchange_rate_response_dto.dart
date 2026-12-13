import 'package:freezed_annotation/freezed_annotation.dart';

part 'exchange_rate_response_dto.freezed.dart';
part 'exchange_rate_response_dto.g.dart';

/// 환율 API 응답 모양 그대로 (https://open.er-api.com/v6/latest/USD).
/// 서버 필드 이름은 `@JsonKey`로 맞추고, 앱이 쓰는 모양(`ExchangeRates`)으로는 mapper가 바꿉니다.
/// 캐시에 저장할 때도 이 모양을 `toJson`으로 그대로 씁니다.
@freezed
abstract class ExchangeRateResponseDto with _$ExchangeRateResponseDto {
  const factory ExchangeRateResponseDto({
    /// "success" 또는 "error"
    required String result,
    @JsonKey(name: 'base_code') String? baseCode,
    @JsonKey(name: 'time_last_update_unix') int? timeLastUpdateUnix,
    @JsonKey(name: 'time_next_update_unix') int? timeNextUpdateUnix,

    /// 기준 통화 1단위 = 각 통화 몇 단위 (USD 기준이면 KRW: 1325.55)
    @Default(<String, double>{}) Map<String, double> rates,

    /// 실패 응답일 때 이유 (예: "unsupported-code")
    @JsonKey(name: 'error-type') String? errorType,
  }) = _ExchangeRateResponseDto;

  const ExchangeRateResponseDto._();

  factory ExchangeRateResponseDto.fromJson(Map<String, Object?> json) =>
      _$ExchangeRateResponseDtoFromJson(json);

  bool get isSuccess => result == 'success';
}
