import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:subday/data/dto/notification_settings_dto.dart';

/// 알림 설정을 기기 키-값 저장소에 JSON 한 덩어리로 저장합니다.
/// 항목마다 키를 나누지 않은 이유: 세 값이 항상 같이 바뀌고 같이 읽히기 때문입니다.
abstract interface class SettingsLocalDataSource {
  /// 저장한 적이 없거나 깨졌으면 null
  Future<NotificationSettingsDto?> readNotificationSettings();
  Future<void> saveNotificationSettings(NotificationSettingsDto dto);
}

class PrefsSettingsLocalDataSource implements SettingsLocalDataSource {
  PrefsSettingsLocalDataSource(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'notification_settings_v1';

  @override
  Future<NotificationSettingsDto?> readNotificationSettings() async {
    final text = await _prefs.getString(_key);
    if (text == null) return null;
    try {
      return NotificationSettingsDto.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
    } on Object {
      return null; // 깨진 값은 저장한 적 없는 것으로 봄 → 기본값
    }
  }

  @override
  Future<void> saveNotificationSettings(NotificationSettingsDto dto) =>
      _prefs.setString(_key, jsonEncode(dto.toJson()));
}
