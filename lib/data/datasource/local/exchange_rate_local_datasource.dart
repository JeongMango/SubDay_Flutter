import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:subday/data/dto/exchange_rate_response_dto.dart';

/// 마지막으로 받은 환율 응답 캐시. DTO를 `toJson`으로 문자열로 만들어 저장합니다.
abstract interface class ExchangeRateLocalDataSource {
  Future<ExchangeRateResponseDto?> read();
  Future<void> save(ExchangeRateResponseDto dto);
}

class PrefsExchangeRateLocalDataSource implements ExchangeRateLocalDataSource {
  PrefsExchangeRateLocalDataSource(this._prefs);

  final SharedPreferencesAsync _prefs;

  /// 저장 모양이 바뀌면 v2로 올려서 옛 캐시를 무시합니다
  static const _key = 'exchange_rate_cache_v1';

  @override
  Future<ExchangeRateResponseDto?> read() async {
    final text = await _prefs.getString(_key);
    if (text == null) return null;
    try {
      return ExchangeRateResponseDto.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
    } on Object {
      return null; // 깨진 캐시는 없는 것으로 봄
    }
  }

  @override
  Future<void> save(ExchangeRateResponseDto dto) =>
      _prefs.setString(_key, jsonEncode(dto.toJson()));
}
