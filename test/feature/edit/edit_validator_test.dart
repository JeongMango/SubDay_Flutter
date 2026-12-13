import 'package:flutter_test/flutter_test.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/edit/edit_state.dart';
import 'package:subday/feature/edit/edit_validator.dart';

void main() {
  group('금액 글자 → 최소 단위', () {
    int? parse(String text, Currency currency) =>
        EditValidator.parseAmountMinor(text, currency);

    test('원화는 정수, 쉼표와 공백은 무시', () {
      expect(parse('17000', Currency.krw), 17000);
      expect(parse(' 17,000 ', Currency.krw), 17000);
    });

    test('원화에 소수점이 있으면 실패 (끝의 점은 허용)', () {
      expect(parse('17000.5', Currency.krw), isNull);
      expect(parse('17000.', Currency.krw), 17000);
    });

    test('달러는 소수점 둘째 자리까지 센트로', () {
      expect(parse('9.99', Currency.usd), 999);
      expect(parse('20', Currency.usd), 2000);
      expect(parse('0.5', Currency.usd), 50);
      expect(parse('9.999', Currency.usd), isNull);
    });

    test('빈 값, 0, 음수, 문자는 실패', () {
      for (final text in ['', '0', '0.00', '-100', 'abc', '1e3']) {
        expect(parse(text, Currency.usd), isNull, reason: text);
      }
    });

    test('최소 단위 → 입력칸 글자', () {
      expect(EditValidator.amountText(const Money(999, Currency.usd)), '9.99');
      expect(
        EditValidator.amountText(const Money(2005, Currency.usd)),
        '20.05',
      );
      expect(EditValidator.amountText(Money.krw(17000)), '17000');
    });
  });

  group('저장 전 검증', () {
    final base = EditState(
      id: 0,
      firstBillingDate: LocalDate(2026, 3, 10),
      name: '넷플릭스',
      amountText: '17000',
    );

    test('이름이 비었으면 emptyName', () {
      final result = EditValidator.validate(base.copyWith(name: '   '));
      expect(result.error, const EditError.emptyName());
      expect(result.subscription, isNull);
    });

    test('금액이 잘못됐으면 invalidAmount', () {
      final result = EditValidator.validate(base.copyWith(amountText: '0'));
      expect(result.error, const EditError.invalidAmount());
    });

    test('체험 종료일이 첫 결제일보다 앞서면 trialBeforeFirstBilling', () {
      final result = EditValidator.validate(
        base.copyWith(freeTrialEndDate: LocalDate(2026, 3, 1)),
      );
      expect(result.error, const EditError.trialBeforeFirstBilling());
    });

    test('통과하면 이름·메모 앞뒤 공백을 지운 구독을 만든다', () {
      final result = EditValidator.validate(
        base.copyWith(name: ' 넷플릭스 ', memo: ' 가족 '),
      );

      expect(result.error, isNull);
      expect(result.subscription?.name, '넷플릭스');
      expect(result.subscription?.memo, '가족');
      expect(result.subscription?.price, Money.krw(17000));
    });
  });
}
