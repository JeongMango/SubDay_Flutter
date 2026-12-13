# 작업 순서표

> 자주 하는 작업의 순서입니다. 칸을 하나씩 채우면 규칙을 빠뜨리지 않습니다.
> 마지막 칸은 항상 "형식 → 분석 → 테스트 통과"입니다.

## 새 API 호출 추가

1. [ ] 응답 JSON 예시를 `test/fixtures/xxx.json`에 저장
2. [ ] `data/dto/xxx_dto.dart`: freezed DTO + `fromJson` (필수 값은 `required`) → [02 5장](02-data-layer.md)
3. [ ] `data/datasource/remote/xxx_remote_datasource.dart`: 인터페이스 + 구현 (`ApiClient` 사용) → [02 4장](02-data-layer.md)
4. [ ] domain 모델이 없으면 `domain/model/`에 추가 → [03 3장](03-domain-model.md)
5. [ ] `data/mapper/xxx_mapper.dart`: `toDomain()` extension
6. [ ] `domain/repository/`에 인터페이스 함수 추가, `data/repository/`에 구현 (`Result`로 감싸기)
7. [ ] `di/datasource_providers.dart`, `di/repository_providers.dart`에 연결
8. [ ] 테스트: fixture JSON → DTO → domain 변환 / Repository 성공·실패 (가짜 DataSource)
9. [ ] `fvm dart run build_runner build` → `fvm dart format lib test` → `fvm flutter analyze` → `fvm flutter test`

## 새 DB 테이블·컬럼 추가 (Drift)

1. [ ] `core/database/tables/`에 테이블 정의 또는 컬럼 추가
2. [ ] `AppDatabase.schemaVersion` 올리기 + `migration`에 변경 단계 추가
3. [ ] `fvm dart run drift_dev make-migrations`: 새 버전 스키마 파일(`drift_schemas/`)과 마이그레이션 테스트(`test/drift/`)를 만듦 → 테스트 채우기
4. [ ] `data/datasource/local/`의 DataSource 수정
5. [ ] mapper (Drift row ↔ domain) 수정
6. [ ] 테스트: 메모리 DB로 저장 → 조회
7. [ ] `decisions.md`에 스키마 변경 이유 기록 (필요할 때)
8. [ ] 코드 생성 → 형식 → 분석 → 테스트

## 새 화면 추가

1. [ ] 독립된 기능이면 `feature/<이름>/` 폴더, 기존 기능의 일부면 그 폴더 안에 → [04 1장](04-feature-screen.md)
2. [ ] `xxx_state.dart`: 조회 화면은 화면 모델, 입력 화면은 입력값 + 동작 플래그 + sealed error
3. [ ] `xxx_notifier.dart`: Repository는 `di/repository_providers.dart`에서 받기
4. [ ] `xxx_screen.dart`: 그리기만, 콜백은 Notifier 함수로
5. [ ] `core/router/app_routes.dart`에 경로, `app_router.dart`에 화면 연결. 다른 화면에서는 경로로 이동
6. [ ] 테스트: Notifier (Fake Repository) + 필요하면 위젯 테스트
7. [ ] 형식 → 분석 → 테스트 (architecture_test 포함)

## 기존 화면에 기능 추가 (버튼, 입력칸 등)

1. [ ] State에 필요한 값 추가 (`@Default`로 기본값)
2. [ ] Notifier에 `onXxx()` 함수 추가 (검증, Repository 호출)
3. [ ] Screen은 값 표시와 콜백 연결만
4. [ ] Notifier 테스트에 시나리오 추가
5. [ ] 형식 → 분석 → 테스트

## 패키지 추가

1. [ ] `fvm flutter pub add <이름>` (dev용은 `dev:<이름>`)
2. [ ] 고른 이유와 버린 대안을 `decisions.md`에 기록
3. [ ] 코드 생성 패키지라면 CI의 `build_runner` 단계로 충분한지 확인
4. [ ] 분석 → 테스트 → `fvm flutter build apk --debug`
