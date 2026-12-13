import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/domain/model/currency.dart';

part 'money.freezed.dart';

/// 금액 + 통화.
/// 금액은 `double` 대신 최소 단위 `int`로 둡니다 (원, 센트). 0.1 + 0.2 ≠ 0.3 같은 오차를 피합니다.
/// 예: 17,000원 = Money(17000, krw), $9.99 = Money(999, usd)
@freezed
abstract class Money with _$Money {
  @Assert('amountMinor >= 0', '금액은 0 이상')
  const factory Money(int amountMinor, Currency currency) = _Money;

  const Money._();

  factory Money.krw(int won) => Money(won, Currency.krw);

  bool get isKrw => currency == Currency.krw;

  Money times(int count) => Money(amountMinor * count, currency);
}
