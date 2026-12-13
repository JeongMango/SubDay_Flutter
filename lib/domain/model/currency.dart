/// 지원하는 통화.
/// [fractionDigits]: 최소 단위가 몇 자리인지 (원 0자리, 달러 2자리 = 센트).
enum Currency {
  krw(code: 'KRW', symbol: '₩', fractionDigits: 0),
  usd(code: 'USD', symbol: r'$', fractionDigits: 2),
  eur(code: 'EUR', symbol: '€', fractionDigits: 2),
  jpy(code: 'JPY', symbol: '¥', fractionDigits: 0);

  const Currency({
    required this.code,
    required this.symbol,
    required this.fractionDigits,
  });

  final String code;
  final String symbol;
  final int fractionDigits;

  /// 최소 단위 몇 개가 1단위인지 (달러 100, 원 1)
  int get minorPerUnit => const [1, 10, 100, 1000][fractionDigits];

  /// 'USD' → Currency.usd. 모르는 코드면 null.
  static Currency? fromCode(String code) {
    for (final c in values) {
      if (c.code == code.toUpperCase()) return c;
    }
    return null;
  }
}
