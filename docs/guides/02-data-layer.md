# 02. 데이터 계층 (data/, di/)

> 언제 읽나: 새 API, 새 DB 테이블, 새 Repository를 만들 때.
> 먼저 읽을 문서: [01-core-network.md](01-core-network.md), [03-domain-model.md](03-domain-model.md)

## 1. 한 줄 요약

**DataSource는 가져오기만, Repository는 합치고 바꾸기만.** 서버·DB 모양(DTO)은 Repository 밖으로 나가지 않습니다.

```
                          domain/repository/subscription_repository.dart   (약속: 인터페이스)
                                        ▲ implements
data/repository/subscription_repository_impl.dart                          (합치기, DTO → domain 변환, Result로 감싸기)
          │                                   │
          ▼                                   ▼
data/datasource/local/...             data/datasource/remote/...          (가져오기만)
  Drift DAO 호출                         ApiClient 호출 + fromJson
          │                                   │
          ▼                                   ▼
   Drift row 클래스                     freezed DTO (data/dto/)              (출처의 모양)
```

## 2. 계층별 책임

| 계층 | 하는 일 | 하지 않는 일 |
|---|---|---|
| **DataSource** | 한 출처(DB 하나, API 하나)에서 읽고 쓰기. JSON → DTO 파싱 | 다른 출처와 합치기, domain 모델 만들기, 오류 메시지 만들기 |
| **DTO** | 출처의 모양 그대로 (`@JsonKey(name: 'rate_krw')` 등) | 앱 규칙, 계산 |
| **mapper** | DTO ↔ domain 모델 변환 (extension) | 통신, DB 접근 |
| **Repository 구현** | 여러 DataSource 합치기 (예: 원격 실패 시 로컬 캐시), mapper 호출, 예외를 `Result`로 | UI 문자열, 화면 상태 |

## 3. 실무 프로젝트에서 가져온 것과 바꾼 것

| | 실무 A | 실무 B | SubDay |
|---|---|---|---|
| DataSource | 있음 (통신 분리) ✅ | 없음 (Repository가 통신+파싱) | **있음, Local/Remote로 나눔** |
| 파싱 | 모델 생성자에서 Map 값을 하나씩 손으로 꺼냄 | freezed `fromJson` ✅ | **freezed `fromJson`** (DTO에서만) |
| 모델 | 값 변경 가능 | 불변 ✅ | **불변** |
| 화면까지 가는 모양 | 응답 모델 그대로 | 서버 응답 모델(결과 코드 포함) 그대로 | **domain 모델만** |
| 인터페이스 | 없음 | 없음 | **domain에 인터페이스, 테스트에서 Fake로 교체** |

## 4. DataSource 작성법

### Remote (API)

```dart
// data/datasource/remote/exchange_rate_remote_datasource.dart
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
    // fromJson이 던지는 TypeError 등을 ParseException으로 바꿈
    final dto = parseDto(json, ExchangeRateResponseDto.fromJson);
    if (!dto.isSuccess) throw AppException.server(statusCode: 200, message: dto.errorType);
    return dto;
  }
}
```

### Local (Drift)

- 테이블 정의와 `AppDatabase`는 `core/database/`에 둡니다 (여러 DataSource가 같은 DB를 씀).
- Local DataSource는 DAO를 감싸고 **Drift row 클래스**를 돌려줍니다. 목록 조회는 `Stream`으로 돌려줘서, 저장하면 화면이 자동으로 갱신되게 합니다 (안드로이드 Room `Flow`와 같은 역할).

```dart
abstract interface class SubscriptionLocalDataSource {
  Stream<List<SubscriptionRow>> watchAll();
  Future<int> upsert(SubscriptionsCompanion row);
  Future<void> delete(int id);
}
```

## 5. DTO 작성법 (freezed 4 + json_serializable)

```dart
// data/dto/exchange_rate_response_dto.dart
@freezed
abstract class ExchangeRateResponseDto with _$ExchangeRateResponseDto {
  const factory ExchangeRateResponseDto({
    required String result,
    @JsonKey(name: 'base_code') String? baseCode,
    @JsonKey(name: 'time_last_update_unix') int? timeLastUpdateUnix,
    @Default(<String, double>{}) Map<String, double> rates,
    @JsonKey(name: 'error-type') String? errorType,
  }) = _ExchangeRateResponseDto;

  factory ExchangeRateResponseDto.fromJson(Map<String, Object?> json) =>
      _$ExchangeRateResponseDtoFromJson(json);
}
```

- 파일 이름은 `xxx_dto.dart`, 클래스 이름은 `XxxDto`로 끝냅니다. domain 모델과 이름으로 구분됩니다.
- **필수 값은 `required`, 정말 없을 수 있는 값만 `?`.** 예전 프로젝트처럼 전부 nullable로 두면 화면마다 `?? ''`가 퍼집니다. 필수 값이 빠진 응답은 `fromJson`에서 실패시키고 `ParseException`으로 바꿉니다.
- `fromJson`은 `Map<String, Object?>`를 받습니다 (`dynamic` 대신, `strict-casts` 규칙).
- 서버 공통 필드(`resultCd`, `resultMsg`)가 있는 API라면 Repository에서 확인하고, 실패면 `ServerException`으로 바꿉니다. 화면은 `resultCd`를 모릅니다.

## 6. mapper 작성법

```dart
// data/mapper/exchange_rate_mapper.dart
extension ExchangeRateDtoMapper on ExchangeRateResponseDto {
  ExchangeRates toDomain() {
    final krwPerBase = rates['KRW'] ?? (throw AppException.parse(...));
    // USD 기준 응답 → 교차 환율: 1 EUR = (1 USD의 원화) / (1 USD의 유로)
    ...
  }
}
```

- 변환은 extension 하나에 모읍니다. Repository 안에서 필드를 하나씩 옮기지 않습니다.
- 변환 테스트를 씁니다: "이 JSON이 들어오면 이 domain 모델이 나온다".

## 7. Repository 구현 작성법

```dart
class ExchangeRateRepositoryImpl implements ExchangeRateRepository {
  ExchangeRateRepositoryImpl(this._remote, this._local);
  final ExchangeRateRemoteDataSource _remote;
  final ExchangeRateLocalDataSource _local;

  @override
  Future<Result<ExchangeRates>> getLatest() async {
    final cached = await _local.read();
    if (cached != null && _isFresh(cached)) {           // 서버의 다음 갱신 시각 전이면 통신 안 함
      return guard(() async => cached.toDomain(), otherwise: _unknown);
    }
    try {
      final fresh = await _remote.fetchLatestUsdBased();
      final rates = fresh.toDomain();                   // 모양이 이상하면 저장 전에 실패
      await _local.save(fresh);                         // DTO를 toJson으로 캐시
      return Result.success(rates);
    } on Object catch (e) {
      if (cached != null) {                             // 원격 실패 → 예전 캐시로 대체
        return guard(() async => cached.toDomain(), otherwise: _unknown);
      }
      return Result.failure(toAppException(e, otherwise: _unknown));
    }
  }
}
```

- 반환 타입은 `Result<T>`(한 번 조회·저장) 또는 `Stream<T>`(계속 관찰)입니다.
- 한 번 조회·저장은 `guard(() => ..., otherwise: ...)`로 감쌉니다 (`data/repository/repository_guard.dart`). `AppException`이 아닌 예외를 어떤 종류로 볼지(`otherwise`)는 Repository가 정합니다. 구독 저장소는 `database`, 환율은 `unknown`.
- Stream은 `.handleError((Object e) => throw toAppException(e, otherwise: ...))`로 에러 종류만 바꿔서 그대로 보냅니다. 화면에서는 `AsyncError`가 됩니다.
- DB 저장 형식: 날짜는 `2026-03-15` 문자열, enum은 이름(`monthly`, `KRW`). DB 값이 이상하면 mapper가 `ParseException`을 던집니다.
- 예외는 Repository에서 멈춥니다. 화면 쪽 Notifier에는 `try-catch`가 없어야 합니다.

## 8. provider 조립 (di/)

안드로이드 버전의 Hilt `DataModule` 역할입니다. **인터페이스 타입으로 선언하고, 구현을 넣습니다.**

```dart
// di/repository_providers.dart
final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) {
  return ExchangeRateRepositoryImpl(
    ref.watch(exchangeRateRemoteDataSourceProvider),
    ref.watch(exchangeRateLocalDataSourceProvider),
    ref.watch(clockProvider),
  );
});
```

| 파일 | 담는 것 |
|---|---|
| `di/core_providers.dart` | ApiClient, AppDatabase, SharedPreferencesAsync, Clock |
| `di/datasource_providers.dart` | DataSource 구현 |
| `di/repository_providers.dart` | Repository 구현 (화면은 이 파일만 import) |

- provider를 파일 하나에 모두 모으면 파일이 계속 길어집니다. 계층별로 파일을 나눕니다.
- 테스트에서는 `repository_providers`의 provider를 Fake로 override합니다.
