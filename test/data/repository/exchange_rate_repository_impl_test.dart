import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/exchange_rate_local_datasource.dart';
import 'package:subday/data/datasource/remote/exchange_rate_remote_datasource.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';
import 'package:subday/data/repository/exchange_rate_repository_impl.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';

import '../../fakes/fixed_clock.dart';
import '../../support/fixtures.dart';

void main() {
  // fixture: 갱신 2026-12-13 00:02 UTC, 다음 갱신 2026-12-14 00:26 UTC
  final serverDto = ExchangeRateResponseDto.fromJson(
    fixtureJson('exchange_rate_usd.json'),
  );
  final beforeNextUpdate = DateTime.utc(2026, 12, 13, 12);
  final afterNextUpdate = DateTime.utc(2026, 12, 14, 12);

  late _FakeRemote remote;
  late _FakeLocal local;

  ExchangeRateRepositoryImpl repository(DateTime now) =>
      ExchangeRateRepositoryImpl(remote, local, FixedClock(now));

  setUp(() {
    remote = _FakeRemote(
      serverDto.copyWith(rates: {...serverDto.rates, 'KRW': 1400}),
    );
    local = _FakeLocal();
  });

  double? usd(Result<ExchangeRates> r) =>
      (r as Success<ExchangeRates>).data.krwPerUnit[Currency.usd];

  test('캐시가 다음 갱신 시각 전이면 통신하지 않고 캐시를 쓴다', () async {
    local.saved = serverDto;

    final result = await repository(beforeNextUpdate).getLatest();

    expect(usd(result), 1325.551385);
    expect(remote.calls, 0);
  });

  test('캐시가 오래됐으면 서버에서 받아 캐시를 바꾼다', () async {
    local.saved = serverDto;

    final result = await repository(afterNextUpdate).getLatest();

    expect(usd(result), 1400);
    expect(remote.calls, 1);
    expect(local.saved?.rates['KRW'], 1400);
  });

  test('캐시가 없으면 서버에서 받는다', () async {
    final result = await repository(beforeNextUpdate).getLatest();

    expect(usd(result), 1400);
    expect(local.saved, isNotNull);
  });

  test('통신이 실패해도 예전 캐시가 있으면 캐시로 성공', () async {
    local.saved = serverDto;
    remote.error = const AppException.network();

    final result = await repository(afterNextUpdate).getLatest();

    expect(usd(result), 1325.551385);
  });

  test('통신이 실패하고 캐시도 없으면 그 오류로 Failure', () async {
    remote.error = const AppException.network();

    final result = await repository(afterNextUpdate).getLatest();

    expect(result, const Result<ExchangeRates>.failure(AppException.network()));
  });

  test('서버 응답에 원화 환율이 없으면 캐시에 저장하지 않는다', () async {
    remote = _FakeRemote(serverDto.copyWith(rates: {'USD': 1}));

    final result = await repository(afterNextUpdate).getLatest();

    expect(result, isA<Failure<ExchangeRates>>());
    expect(local.saved, isNull);
  });
}

class _FakeRemote implements ExchangeRateRemoteDataSource {
  _FakeRemote(this.response);

  final ExchangeRateResponseDto response;
  AppException? error;
  int calls = 0;

  @override
  Future<ExchangeRateResponseDto> fetchLatestUsdBased() async {
    calls++;
    if (error case final e?) throw e;
    return response;
  }
}

class _FakeLocal implements ExchangeRateLocalDataSource {
  ExchangeRateResponseDto? saved;

  @override
  Future<ExchangeRateResponseDto?> read() async => saved;

  @override
  Future<void> save(ExchangeRateResponseDto dto) async => saved = dto;
}
