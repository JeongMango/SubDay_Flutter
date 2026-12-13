import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/money.dart';

part 'currency_converter.freezed.dart';

/// 원화 합계 결과
@freezed
abstract class KrwTotal with _$KrwTotal {
  const factory KrwTotal({
    /// 환산할 수 있었던 금액의 원화 합계
    required int won,

    /// 환율이 없어서 합계에서 뺀 통화 (화면에 "환율 정보 없음" 표시)
    @Default(<Currency>{}) Set<Currency> missingRates,
  }) = _KrwTotal;
}

/// 외화 → 원화 환산. 원 단위에서 반올림합니다.
abstract final class CurrencyConverter {
  /// 환율이 없으면 null
  static int? toKrw(Money money, ExchangeRates? rates) {
    if (money.isKrw) return money.amountMinor;
    final rate = rates?.rateOf(money.currency);
    if (rate == null) return null;
    return (money.amountMinor * rate / money.currency.minorPerUnit).round();
  }

  /// 통화별 합계를 원화 하나로 합칩니다. 환율이 없는 통화는 빼고 [KrwTotal.missingRates]에 담습니다.
  static KrwTotal sumInKrw(
    Map<Currency, int> totalsByCurrency,
    ExchangeRates? rates,
  ) {
    var won = 0;
    final missing = <Currency>{};
    totalsByCurrency.forEach((currency, amountMinor) {
      final converted = toKrw(Money(amountMinor, currency), rates);
      if (converted == null) {
        missing.add(currency);
      } else {
        won += converted;
      }
    });
    return KrwTotal(won: won, missingRates: missing);
  }
}
