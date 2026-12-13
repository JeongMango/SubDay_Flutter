import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';
import 'package:subday/data/mapper/exchange_rate_mapper.dart';
import 'package:subday/domain/model/currency.dart';

import '../../support/fixtures.dart';

void main() {
  final dto = ExchangeRateResponseDto.fromJson(
    fixtureJson('exchange_rate_usd.json'),
  );

  test('USD 기준 응답에서 원화 환율을 바로 읽는다', () {
    expect(dto.toDomain().krwPerUnit[Currency.usd], 1325.551385);
  });

  test('유로·엔은 달러를 거쳐 계산한다 (교차 환율)', () {
    final rates = dto.toDomain();

    expect(rates.krwPerUnit[Currency.eur], closeTo(1430.77, 0.01));
    expect(rates.krwPerUnit[Currency.jpy], closeTo(8.2167, 0.0001));
  });

  test('앱이 지원하지 않는 통화(GBP)는 버리고, 원화는 표에 넣지 않는다', () {
    expect(dto.toDomain().krwPerUnit.keys, {
      Currency.usd,
      Currency.eur,
      Currency.jpy,
    });
  });

  test('갱신 시각은 UTC로', () {
    expect(dto.toDomain().updatedAt, DateTime.utc(2026, 12, 13, 0, 2, 32));
  });

  test('원화 환율이 없거나 실패 응답이면 ParseException', () {
    expect(
      () => dto.copyWith(rates: {'USD': 1}).toDomain(),
      throwsA(isA<ParseException>()),
    );
    expect(
      () => dto.copyWith(result: 'error').toDomain(),
      throwsA(isA<ParseException>()),
    );
  });
}
