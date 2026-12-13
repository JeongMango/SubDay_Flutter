import 'package:drift/drift.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/data/mapper/value_parsers.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';

/// DB 모양 → domain 모델
extension SubscriptionRowMapper on SubscriptionRow {
  /// DB 값이 예상과 다르면 [ParseException]을 던집니다.
  Subscription toDomain() {
    return Subscription(
      id: id,
      name: name,
      price: Money(amountMinor, parseCurrency(currencyCode)),
      billingCycle: parseBillingCycle(billingCycle),
      firstBillingDate: parseLocalDate(firstBillingDate),
      freeTrialEndDate: freeTrialEndDate == null
          ? null
          : parseLocalDate(freeTrialEndDate!),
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
