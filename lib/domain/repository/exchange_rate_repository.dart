import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/exchange_rates.dart';

/// 원화 환율 약속
abstract interface class ExchangeRateRepository {
  /// 최신 환율. 캐시가 아직 유효하면 통신하지 않습니다.
  /// 통신이 실패해도 예전 캐시가 있으면 그걸 성공으로 돌려줍니다.
  Future<Result<ExchangeRates>> getLatest();
}
