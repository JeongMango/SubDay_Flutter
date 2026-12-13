import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/exchange_rate_local_datasource.dart';
import 'package:subday/data/datasource/remote/exchange_rate_remote_datasource.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';
import 'package:subday/data/mapper/exchange_rate_mapper.dart';
import 'package:subday/data/repository/repository_guard.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/repository/exchange_rate_repository.dart';
import 'package:subday/domain/time/clock.dart';

/// Remote와 Local 두 DataSource를 합치는 곳.
///
/// 1. 캐시가 있고 서버의 다음 갱신 시각 전이면 → 캐시 (통신 안 함)
/// 2. 아니면 서버에서 받음 → 성공하면 캐시에 저장
/// 3. 통신이 실패하면 → 예전 캐시라도 있으면 그것, 없으면 Failure
class ExchangeRateRepositoryImpl implements ExchangeRateRepository {
  ExchangeRateRepositoryImpl(this._remote, this._local, this._clock);

  final ExchangeRateRemoteDataSource _remote;
  final ExchangeRateLocalDataSource _local;
  final Clock _clock;

  @override
  Future<Result<ExchangeRates>> getLatest() async {
    final cached = await _local.read();
    if (cached != null && _isFresh(cached)) {
      return guard(() async => cached.toDomain(), otherwise: _unknown);
    }

    try {
      final fresh = await _remote.fetchLatestUsdBased();
      final rates = fresh.toDomain(); // 모양이 이상하면 저장하기 전에 실패
      await _local.save(fresh);
      return Result.success(rates);
    } on Object catch (e) {
      if (cached != null) {
        return guard(() async => cached.toDomain(), otherwise: _unknown);
      }
      return Result.failure(toAppException(e, otherwise: _unknown));
    }
  }

  bool _isFresh(ExchangeRateResponseDto dto) {
    final next = dto.timeNextUpdateUnix;
    if (next == null) return false;
    return _clock.now().toUtc().isBefore(
      DateTime.fromMillisecondsSinceEpoch(next * 1000, isUtc: true),
    );
  }
}

AppException _unknown(Object e) => AppException.unknown(message: e.toString());
