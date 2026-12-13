import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/billing/currency_converter.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/model/money.dart';

void main() {
  final rates = ExchangeRates(
    krwPerUnit: {Currency.usd: 1400, Currency.jpy: 9.5},
    updatedAt: DateTime.utc(2026, 12, 14),
  );

  group('원화 환산', () {
    test('14 \$20, 1달러 1,400원이면 28,000원', () {
      expect(
        CurrencyConverter.toKrw(const Money(2000, Currency.usd), rates),
        28000,
      );
    });

    test('14-1 원 단위에서 반올림한다 (\$9.99 × 1,400 = 13,986원)', () {
      expect(
        CurrencyConverter.toKrw(const Money(999, Currency.usd), rates),
        13986,
      );
    });

    test('14-2 소수점 없는 통화도 환산한다 (¥1,500 × 9.5 = 14,250원)', () {
      expect(
        CurrencyConverter.toKrw(const Money(1500, Currency.jpy), rates),
        14250,
      );
    });

    test('원화는 환율표가 없어도 그대로', () {
      expect(CurrencyConverter.toKrw(Money.krw(17000), null), 17000);
    });

    test('15 환율 정보가 없으면 null', () {
      expect(
        CurrencyConverter.toKrw(const Money(1000, Currency.eur), rates),
        isNull,
      );
      expect(
        CurrencyConverter.toKrw(const Money(1000, Currency.usd), null),
        isNull,
      );
    });
  });

  group('원화 합계', () {
    test('15-1 환율이 없는 통화는 합계에서 빼고 따로 알린다', () {
      final total = CurrencyConverter.sumInKrw({
        Currency.krw: 17000,
        Currency.usd: 2000,
        Currency.eur: 1000,
      }, rates);

      expect(
        total,
        const KrwTotal(won: 17000 + 28000, missingRates: {Currency.eur}),
      );
    });
  });
}
