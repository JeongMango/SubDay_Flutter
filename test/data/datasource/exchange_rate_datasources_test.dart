import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/network/api_client.dart';
import 'package:subday/data/datasource/local/exchange_rate_local_datasource.dart';
import 'package:subday/data/datasource/remote/exchange_rate_remote_datasource.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/fixtures.dart';

void main() {
  group('Remote: 환율 API', () {
    ExchangeRateRemoteDataSource remote(String body, {int status = 200}) {
      final adapter = FakeHttpAdapter(
        (_) => FakeHttpAdapter.json(body, status: status),
      );
      return ExchangeRateRemoteDataSourceImpl(ApiClient(fakeDio(adapter)));
    }

    test('USD 기준 최신 환율을 DTO로 받는다', () async {
      final dto = await remote(fixtureText('exchange_rate_usd.json'))
          .fetchLatestUsdBased();

      expect(dto.rates['KRW'], 1325.551385);
    });

    test('result가 error면 ServerException', () async {
      await expectLater(
        remote('{"result":"error","error-type":"quota-reached"}')
            .fetchLatestUsdBased(),
        throwsA(
          isA<ServerException>().having(
            (e) => e.message,
            'message',
            'quota-reached',
          ),
        ),
      );
    });

    test('응답 모양이 다르면 ParseException', () async {
      await expectLater(
        remote('{"rates":"없음"}').fetchLatestUsdBased(),
        throwsA(isA<ParseException>()),
      );
    });
  });

  group('Local: 환율 캐시', () {
    late PrefsExchangeRateLocalDataSource local;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      local = PrefsExchangeRateLocalDataSource(SharedPreferencesAsync());
    });

    test('저장한 적이 없으면 null', () async {
      expect(await local.read(), isNull);
    });

    test('저장하고 다시 읽으면 같은 DTO', () async {
      final dto = ExchangeRateResponseDto.fromJson(
        fixtureJson('exchange_rate_usd.json'),
      );

      await local.save(dto);

      expect(await local.read(), dto);
    });

    test('캐시가 깨져 있으면 없는 것으로 본다', () async {
      await SharedPreferencesAsync().setString(
        'exchange_rate_cache_v1',
        '{깨진 json',
      );

      expect(await local.read(), isNull);
    });
  });
}
