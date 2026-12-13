import 'package:subday/core/error/app_exception.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/time/local_date.dart';

/// 저장된 글자 값을 domain 값으로 바꿉니다. DB 행과 백업 파일이 같은 규칙을 씁니다.
/// 모르는 값이면 [ParseException]을 던집니다.
Currency parseCurrency(String code) =>
    Currency.fromCode(code) ??
    (throw AppException.parse(message: '모르는 통화 코드: $code'));

BillingCycle parseBillingCycle(String name) {
  for (final cycle in BillingCycle.values) {
    if (cycle.name == name) return cycle;
  }
  throw AppException.parse(message: '모르는 결제 주기: $name');
}

LocalDate parseLocalDate(String iso) {
  try {
    return LocalDate.parse(iso);
  } on Object {
    throw AppException.parse(message: '날짜 형식이 아님: $iso');
  }
}
