import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/mapper/backup_mapper.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';

void main() {
  final subscription = Subscription(
    id: 9,
    name: '디즈니+',
    price: const Money(999, Currency.usd),
    billingCycle: BillingCycle.yearly,
    firstBillingDate: LocalDate(2026, 2, 28),
    freeTrialEndDate: LocalDate(2026, 3, 7),
    memo: '메모',
  );

  test('domain → 파일 모양: id는 넣지 않고 값은 글자로', () {
    expect(subscription.toBackupDto().toJson(), {
      'name': '디즈니+',
      'amount_minor': 999,
      'currency': 'USD',
      'billing_cycle': 'yearly',
      'first_billing_date': '2026-02-28',
      'free_trial_end_date': '2026-03-07',
      'memo': '메모',
    });
  });

  test('파일 모양 → domain: id는 0(새 구독)이고 나머지는 같다', () {
    expect(subscription.toBackupDto().toDomain(), subscription.copyWith(id: 0));
  });

  test('이름 앞뒤 공백은 지운다', () {
    final dto = subscription.toBackupDto().copyWith(name: '  디즈니+ ');
    expect(dto.toDomain().name, '디즈니+');
  });

  group('앱 규칙에 맞지 않으면 ParseException', () {
    final valid = subscription.toBackupDto();
    final cases = {
      '빈 이름': valid.copyWith(name: '  '),
      '음수 금액': valid.copyWith(amountMinor: -1),
      '모르는 통화': valid.copyWith(currency: 'BTC'),
      '모르는 주기': valid.copyWith(billingCycle: 'daily'),
      '날짜 형식 아님': valid.copyWith(firstBillingDate: '2026/02/28'),
      '체험 종료일 형식 아님': valid.copyWith(freeTrialEndDate: 'soon'),
    };
    for (final MapEntry(key: name, value: dto) in cases.entries) {
      test(name, () {
        expect(dto.toDomain, throwsA(isA<ParseException>()));
      });
    }
  });
}
