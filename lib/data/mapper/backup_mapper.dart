import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/dto/backup_dto.dart';
import 'package:subday/data/mapper/value_parsers.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';

extension SubscriptionToBackup on Subscription {
  BackupSubscriptionDto toBackupDto() => BackupSubscriptionDto(
    name: name,
    amountMinor: price.amountMinor,
    currency: price.currency.code,
    billingCycle: billingCycle.name,
    firstBillingDate: firstBillingDate.toString(),
    freeTrialEndDate: freeTrialEndDate?.toString(),
    memo: memo,
  );
}

extension BackupSubscriptionMapper on BackupSubscriptionDto {
  /// 파일 값이 앱 규칙에 맞지 않으면 [ParseException]. id는 0(새 구독).
  Subscription toDomain() {
    if (name.trim().isEmpty) {
      throw const AppException.parse(message: '이름이 비어 있는 구독');
    }
    if (amountMinor < 0) {
      throw AppException.parse(message: '금액이 음수: $name');
    }
    return Subscription(
      id: 0,
      name: name.trim(),
      price: Money(amountMinor, parseCurrency(currency)),
      billingCycle: parseBillingCycle(billingCycle),
      firstBillingDate: parseLocalDate(firstBillingDate),
      freeTrialEndDate: freeTrialEndDate == null
          ? null
          : parseLocalDate(freeTrialEndDate!),
      memo: memo,
    );
  }
}
