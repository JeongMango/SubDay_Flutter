import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/model/currency.dart';

part 'exchange_rates.freezed.dart';

/// 원화 환율표. "외화 1단위 = 몇 원" (예: usd → 1400.0).
/// 서버 응답 모양과 상관없이 앱은 이 모양만 씁니다.
@freezed
abstract class ExchangeRates with _$ExchangeRates {
  const factory ExchangeRates({
    required Map<Currency, double> krwPerUnit,
    required DateTime updatedAt,
  }) = _ExchangeRates;

  const ExchangeRates._();

  /// 원화는 항상 1, 표에 없는 통화는 null
  double? rateOf(Currency currency) =>
      currency == Currency.krw ? 1 : krwPerUnit[currency];
}
