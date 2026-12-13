import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/database/app_database.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/mapper/subscription_mapper.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

void main() {
  group('DB 행 → domain 모델', () {
    test('모든 값을 domain 모양으로 바꾼다', () {
      final subscription = _row().toDomain();

      expect(
        subscription,
        Subscription(
          id: 3,
          name: 'ChatGPT',
          price: const Money(2000, Currency.usd),
          billingCycle: BillingCycle.monthly,
          firstBillingDate: LocalDate(2026, 1, 31),
          freeTrialEndDate: LocalDate(2026, 2, 14),
          memo: '회사 카드',
        ),
      );
    });

    test('모르는 통화 코드면 ParseException', () {
      expect(
        () => _row(currencyCode: 'XXX').toDomain(),
        throwsA(isA<ParseException>()),
      );
    });

    test('모르는 결제 주기면 ParseException', () {
      expect(
        () => _row(billingCycle: 'daily').toDomain(),
        throwsA(isA<ParseException>()),
      );
    });

    test('날짜 형식이 아니면 ParseException', () {
      expect(
        () => _row(firstBillingDate: '2026/01/31').toDomain(),
        throwsA(isA<ParseException>()),
      );
    });
  });

  group('domain 모델 → DB 값', () {
    test('id가 0이면 id를 비워서 DB가 정하게 한다', () {
      final companion = _subscription(id: 0).toCompanion();
      expect(companion.id.present, isFalse);
    });

    test('날짜는 ISO 문자열, 주기와 통화는 이름으로 저장한다', () {
      final companion = _subscription(id: 3).toCompanion();

      expect(companion.id.value, 3);
      expect(companion.firstBillingDate.value, '2026-01-31');
      expect(companion.freeTrialEndDate.value, isNull);
      expect(companion.billingCycle.value, 'yearly');
      expect(companion.currencyCode.value, 'USD');
      expect(companion.amountMinor.value, 2000);
    });
  });
}

SubscriptionRow _row({
  String currencyCode = 'USD',
  String billingCycle = 'monthly',
  String firstBillingDate = '2026-01-31',
}) => SubscriptionRow(
  id: 3,
  name: 'ChatGPT',
  amountMinor: 2000,
  currencyCode: currencyCode,
  billingCycle: billingCycle,
  firstBillingDate: firstBillingDate,
  freeTrialEndDate: '2026-02-14',
  memo: '회사 카드',
);

Subscription _subscription({required int id}) => Subscription(
  id: id,
  name: 'ChatGPT',
  price: const Money(2000, Currency.usd),
  billingCycle: BillingCycle.yearly,
  firstBillingDate: LocalDate(2026, 1, 31),
);
