# SubDay (Flutter)

매달 나가는 구독료를 등록하면 결제 전에 알려 주고, 한 달 지출을 보여 주는 앱입니다.
같은 앱의 안드로이드(Compose) 버전을 Flutter로 다시 만들었습니다.

## 이 프로젝트에서 보여 주려는 것

실무 Flutter 프로젝트 두 개의 장점을 합친 구조입니다.

- **DataSource 계층** (실무 프로젝트 A): 통신과 DB 접근을 Repository에서 분리
- **freezed 불변 모델과 JSON 파싱** (실무 프로젝트 B): `fromJson`, `copyWith` 자동 생성
- **보완:** DTO와 domain 모델 분리, Repository 인터페이스와 Fake 테스트, 계층 의존 규칙 테스트

자세한 내용: [docs/architecture.md](docs/architecture.md), [docs/decisions.md](docs/decisions.md)

## 기술 스택

Flutter 3.50.3 (FVM) · Riverpod 3 · freezed 4 · Drift · Dio · go_router · GitHub Actions

## 시작하기

```bash
brew install fvm
fvm install          # .fvmrc의 Flutter 버전 설치
fvm flutter pub get
fvm dart run build_runner build
fvm flutter test
fvm flutter run
```

## 문서

| 문서 | 내용 |
|---|---|
| [docs/plan.md](docs/plan.md) | 기능 범위, 결제일 계산 규칙, 마일스톤 |
| [docs/architecture.md](docs/architecture.md) | 계층 구조와 데이터 흐름 |
| [docs/guides/](docs/guides/) | 계층별 작성 가이드와 작업 순서표 |
| [docs/decisions.md](docs/decisions.md) | 설계 결정 기록 |
| [docs/commit-convention.md](docs/commit-convention.md) | 커밋 메시지 규칙 |
