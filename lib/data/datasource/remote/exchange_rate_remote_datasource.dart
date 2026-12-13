import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/network/api_client.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';

/// 환율 API 호출. 응답을 DTO로 파싱하는 것까지만 합니다.
abstract interface class ExchangeRateRemoteDataSource {
  Future<ExchangeRateResponseDto> fetchLatestUsdBased();
}

class ExchangeRateRemoteDataSourceImpl implements ExchangeRateRemoteDataSource {
  ExchangeRateRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  static const _latestUsdPath = '/v6/latest/USD';

  @override
  Future<ExchangeRateResponseDto> fetchLatestUsdBased() async {
    final json = await _client.getJson(_latestUsdPath);
    final dto = parseDto(json, ExchangeRateResponseDto.fromJson);
    if (!dto.isSuccess) {
      throw AppException.server(statusCode: 200, message: dto.errorType);
    }
    return dto;
  }
}

/// `fromJson`이 모양이 다른 JSON에서 던지는 예외(TypeError 등)를 [ParseException]으로 바꿉니다.
T parseDto<T>(
  Map<String, Object?> json,
  T Function(Map<String, Object?> json) fromJson,
) {
  try {
    return fromJson(json);
  } on Object catch (e) {
    throw AppException.parse(message: '응답 모양이 다름: $e');
  }
}
