import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';

/// API 응답(USD 기준) → 앱의 원화 환율표.
///
/// USD 기준 응답을 받아 교차 환율로 계산합니다: 1 EUR = (1 USD의 원화) / (1 USD의 유로).
/// KRW 기준 응답은 USD가 0.000755처럼 유효숫자 3자리뿐이라 뒤집으면 1달러에 1원 가까이 틀립니다.
extension ExchangeRateDtoMapper on ExchangeRateResponseDto {
  ExchangeRates toDomain() {
    final krwPerBase = rates['KRW'];
    final updatedUnix = timeLastUpdateUnix;
    if (!isSuccess || krwPerBase == null || updatedUnix == null) {
      throw const AppException.parse(message: '환율 응답에 원화 환율이나 갱신 시각이 없음');
    }

    final krwPerUnit = <Currency, double>{};
    for (final currency in Currency.values) {
      if (currency == Currency.krw) continue;
      final unitsPerBase = rates[currency.code];
      if (unitsPerBase == null || unitsPerBase <= 0) continue; // 없는 통화는 비워 둠
      krwPerUnit[currency] = krwPerBase / unitsPerBase;
    }

    return ExchangeRates(
      krwPerUnit: krwPerUnit,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        updatedUnix * 1000,
        isUtc: true,
      ),
    );
  }
}
