import 'package:drift/drift.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

/// DB 모양 → domain 모델
extension SubscriptionRowMapper on SubscriptionRow {
  /// DB 값이 예상과 다르면 [ParseException]을 던집니다.
  Subscription toDomain() {
    final currency =
        Currency.fromCode(currencyCode) ??
        (throw AppException.parse(message: '모르는 통화 코드: $currencyCode'));
    return Subscription(
      id: id,
      name: name,
      price: Money(amountMinor, currency),
      billingCycle: _cycle(billingCycle),
      firstBillingDate: _date(firstBillingDate),
      freeTrialEndDate: freeTrialEndDate == null
          ? null
          : _date(freeTrialEndDate!),
      memo: memo,
    );
  }
}

/// domain 모델 → DB에 넣을 값. id가 0이면 새 행(id는 DB가 정함).
extension SubscriptionToRow on Subscription {
  SubscriptionsCompanion toCompanion() {
    return SubscriptionsCompanion(
      id: id == 0 ? const Value.absent() : Value(id),
      name: Value(name),
      amountMinor: Value(price.amountMinor),
      currencyCode: Value(price.currency.code),
      billingCycle: Value(billingCycle.name),
      firstBillingDate: Value(firstBillingDate.toString()),
      freeTrialEndDate: Value(freeTrialEndDate?.toString()),
      memo: Value(memo),
    );
  }
}

BillingCycle _cycle(String name) {
  for (final cycle in BillingCycle.values) {
    if (cycle.name == name) return cycle;
  }
  throw AppException.parse(message: '모르는 결제 주기: $name');
}

LocalDate _date(String iso) {
  try {
    return LocalDate.parse(iso);
  } on Object {
    throw AppException.parse(message: '날짜 형식이 아님: $iso');
  }
}
