import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/currency.dart';
import 'package:subday/domain/model/exchange_rates.dart';
import 'package:subday/domain/repository/exchange_rate_repository.dart';

/// 정해 둔 환율을 돌려주는 가짜. [rates]가 null이면 실패.
class FakeExchangeRateRepository implements ExchangeRateRepository {
  FakeExchangeRateRepository({this.rates});

  /// 1달러 1,400원
  FakeExchangeRateRepository.usd1400()
    : rates = ExchangeRates(
        krwPerUnit: {Currency.usd: 1400},
        updatedAt: DateTime.utc(2026, 3, 9),
      );

  ExchangeRates? rates;
  int calls = 0;

  @override
  Future<Result<ExchangeRates>> getLatest() async {
    calls++;
    final r = rates;
    return r == null
        ? const Result.failure(AppException.network())
        : Result.success(r);
  }
}
