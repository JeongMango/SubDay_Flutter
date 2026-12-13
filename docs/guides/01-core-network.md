# 01. 통신 (core/network, core/error)

> 언제 읽나: 새 API를 호출하거나, 통신 오류 처리를 바꿀 때.
> 다음 문서: [02-data-layer.md](02-data-layer.md)

## 1. 한 줄 요약

**Dio 설정과 오류 변환은 `core/network`에 한 번만 둡니다.** Remote DataSource는 `ApiClient`만 쓰고, Dio를 직접 만들지 않습니다.

```
Remote DataSource ──▶ ApiClient ──▶ Dio (+ 인터셉터)
        ▲                 │
        └── Map<String, Object?> 또는 AppException
```

## 2. 파일과 역할

| 파일 | 역할 |
|---|---|
| `core/network/dio_factory.dart` | `BaseOptions`(baseUrl, timeout), 디버그 빌드에서만 로그 인터셉터 |
| `core/network/api_client.dart` | `getJson`. 응답 body를 `Map<String, Object?>`로 돌려주고, 실패는 `AppException`으로 바꿔 던짐 |
| `di/core_providers.dart` | API마다 `ApiClient` provider (`exchangeRateApiClientProvider`) |
| `core/error/app_exception.dart` | 앱 전체에서 쓰는 오류 종류 (freezed sealed) |
| `core/error/result.dart` | Repository가 돌려주는 `Result<T>` (성공 / 실패) |

## 3. 실무 프로젝트와 비교

| | 실무 A | 실무 B | SubDay |
|---|---|---|---|
| 응답 형태 | 성공 여부와 데이터를 직접 담은 Map | Dio `Response` 그대로 | body `Map<String, Object?>` |
| 실패 처리 | 받은 예외를 그대로 다시 던짐 | 예외 종류 하나로 뭉침 | `AppException`을 종류별로 나눔 |
| 로딩 표시 | 인터셉터에서 전역 로딩 | 화면 State | 화면 State (인터셉터는 로그만) |

로딩을 인터셉터에서 전역으로 띄우면, 화면이 "지금 무엇을 기다리는지" 모르고 테스트하기도 어렵습니다. 그래서 로딩은 화면 State가 책임집니다.

## 4. 오류 종류

```dart
@freezed
sealed class AppException with _$AppException implements Exception {
  const factory AppException.network() = NetworkException;          // 연결 안 됨, timeout
  const factory AppException.server({required int statusCode, String? message}) = ServerException;
  const factory AppException.parse({required String message}) = ParseException; // JSON 모양이 다름
  const factory AppException.database({required String message}) = DatabaseException;
  const factory AppException.unknown({required String message}) = UnknownException;
}
```

- 화면은 `switch`로 종류마다 메시지를 고릅니다. 문자열 `e.toString().replaceAll('Exception: ', '')` 같은 처리를 하지 않습니다.
- `DioException` → `AppException` 변환은 `ApiClient` **한 곳**에서만 합니다. 시간 초과·연결 실패(`transformTimeout` 포함) → `network`, 4xx·5xx → `server`.
- `switch`에 `default`를 두지 않습니다. Dio가 오류 종류를 추가하면 컴파일 에러로 바로 알 수 있습니다 (5.11에서 `transformTimeout`이 추가된 걸 이렇게 발견).

## 5. 규칙

- baseUrl, timeout은 `dio_factory.dart`에만 씁니다.
- SSL 인증서 검증을 끄지 않습니다. 공개 API는 정상 인증서를 씁니다.
- API 경로는 해당 Remote DataSource 파일 안에 상수로 둡니다. (API가 많아지면 한 파일로 모음)
- 안드로이드 인터넷 권한은 `android/app/src/main/AndroidManifest.xml`에 있습니다. debug 매니페스트에만 있으면 출시 빌드에서 통신이 조용히 실패합니다.
- 로그는 `print` 대신 로거를 씁니다. (lint `avoid_print`)

## 6. 테스트

- `ApiClient`는 Dio를 주입받으므로, 테스트에서는 가짜 어댑터(`test/support/fake_http_adapter.dart`)를 넣어 응답을 흉내 냅니다. 실제 인터넷은 쓰지 않습니다.
- 확인할 것: 200 → Map 반환 / timeout → `NetworkException` / 500 → `ServerException(statusCode: 500)`.
- 자세한 방법은 [05-testing.md](05-testing.md).
