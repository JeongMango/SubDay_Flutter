import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/feature/edit/edit_state.dart';

/// 입력값 검증. 성공하면 저장할 [Subscription], 실패하면 [EditError].
abstract final class EditValidator {
  static ({Subscription? subscription, EditError? error}) validate(
    EditState state,
  ) {
    final name = state.name.trim();
    if (name.isEmpty) {
      return (subscription: null, error: const EditError.emptyName());
    }

    final amount = parseAmountMinor(state.amountText, state.currency);
    if (amount == null) {
      return (subscription: null, error: const EditError.invalidAmount());
    }

    final trialEnd = state.freeTrialEndDate;
    if (trialEnd != null && trialEnd.isBefore(state.firstBillingDate)) {
      return (
        subscription: null,
        error: const EditError.trialBeforeFirstBilling(),
      );
    }

    return (
      subscription: Subscription(
        id: state.id,
        name: name,
        price: Money(amount, state.currency),
        billingCycle: state.billingCycle,
        firstBillingDate: state.firstBillingDate,
        freeTrialEndDate: trialEnd,
        memo: state.memo.trim(),
      ),
      error: null,
    );
  }

  /// 입력한 글자를 최소 단위 금액으로. "17,000" → 17000원, "9.99" → 999센트.
  /// 빈 값, 0 이하, 소수점 자리가 통화보다 많으면 null.
  static int? parseAmountMinor(String text, Currency currency) {
    final cleaned = text.replaceAll(',', '').trim();
    final match = RegExp(r'^(\d+)(?:\.(\d*))?$').firstMatch(cleaned);
    if (match == null) return null;

    final fraction = match.group(2) ?? '';
    if (fraction.length > currency.fractionDigits) return null;

    final unit = int.parse(match.group(1)!);
    final minor = fraction.isEmpty
        ? 0
        : int.parse(fraction.padRight(currency.fractionDigits, '0'));
    final amount = unit * currency.minorPerUnit + minor;
    return amount > 0 ? amount : null;
  }

  /// 저장된 금액을 입력칸 글자로. 999센트 → "9.99", 17000원 → "17000"
  static String amountText(Money money) {
    final currency = money.currency;
    if (currency.fractionDigits == 0) return money.amountMinor.toString();
    final unit = money.amountMinor ~/ currency.minorPerUnit;
    final fraction = (money.amountMinor % currency.minorPerUnit)
        .toString()
        .padLeft(currency.fractionDigits, '0');
    return '$unit.$fraction';
  }
}
