import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/data/datasource/remote/exchange_rate_remote_datasource.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';

import '../../support/fixtures.dart';

void main() {
  test('실제 API 응답을 DTO로 읽는다 (정수 1도 double로)', () {
    final dto = ExchangeRateResponseDto.fromJson(
      fixtureJson('exchange_rate_usd.json'),
    );

    expect(dto.isSuccess, isTrue);
    expect(dto.baseCode, 'USD');
    expect(dto.timeLastUpdateUnix, 1797120152);
    expect(dto.timeNextUpdateUnix, 1797207982);
    expect(dto.rates['USD'], 1.0);
    expect(dto.rates['KRW'], 1325.551385);
  });

  test('toJson으로 저장하고 fromJson으로 다시 읽으면 같은 값 (캐시 왕복)', () {
    final dto = ExchangeRateResponseDto.fromJson(
      fixtureJson('exchange_rate_usd.json'),
    );

    expect(ExchangeRateResponseDto.fromJson(dto.toJson()), dto);
  });

  test('실패 응답은 error-type을 읽는다', () {
    final dto = ExchangeRateResponseDto.fromJson({
      'result': 'error',
      'error-type': 'unsupported-code',
    });

    expect(dto.isSuccess, isFalse);
    expect(dto.errorType, 'unsupported-code');
    expect(dto.rates, isEmpty);
  });

  test('필수 값(result)이 없거나 타입이 다르면 ParseException', () {
    expect(
      () => parseDto({'rates': {}}, ExchangeRateResponseDto.fromJson),
      throwsA(isA<ParseException>()),
    );
    expect(
      () => parseDto({
        'result': 'success',
        'rates': {'KRW': 'abc'},
      }, ExchangeRateResponseDto.fromJson),
      throwsA(isA<ParseException>()),
    );
  });
}
