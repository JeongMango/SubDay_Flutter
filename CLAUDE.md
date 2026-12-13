# SubDay (Flutter) 프로젝트 규칙

구독 결제일을 알려 주는 앱의 Flutter 버전입니다. 안드로이드 버전(`/Applications/doc/JMG/android/SubDay/Android`)과 같은 기능을 만듭니다.
이직용 포트폴리오가 목적이라, 빨리 만드는 것보다 **설계 이유를 설명할 수 있는 것**이 우선입니다.

이 프로젝트의 핵심 주제는 **실무 Flutter 프로젝트 두 개의 장점을 합친 구조**입니다.
- 실무 프로젝트 A: DataSource 계층으로 통신을 분리 → 가져옴
- 실무 프로젝트 B: freezed로 불변 모델, JSON을 `fromJson`으로 받기 → 가져옴
- 두 프로젝트에서 아쉬웠던 점(손으로 하는 파싱, 서버 응답 모양이 화면까지 올라옴, 테스트 불가)은 보완합니다.
- 자세한 비교는 `docs/architecture.md` 1장.

## 진행 방식

- **모든 설명, 진행 보고, 질문은 한국어로 씁니다.** 영어는 코드, 파일 이름, 라이브러리 이름에만 씁니다.
- 작업 보고는 ① 무엇을 왜 → ② 어떻게 해결하기로 했는지 → ③ 파일별로 바뀐 코드와 설명 순서로 씁니다.
- 새 개념은 짧게 설명하고 진행합니다. 작업 전에 할 일과 이유를 먼저 말하고, 큰 작업은 단계로 나눕니다.
- **마일스톤(또는 그 안의 단계)을 마칠 때마다 Claude가 커밋하고 push합니다.** 순서: 형식 → 분석 → 테스트 통과 → 커밋(`docs/commit-convention.md` 형식) → push → GitHub CI 통과 확인 → 다음 단계. CI가 실패하면 다음 단계로 넘어가지 않고 먼저 고칩니다.
- 고민한 설계 선택은 `docs/decisions.md`에 "선택 / 이유 / 버린 대안"으로 기록합니다.
- 마일스톤과 기능 범위는 `docs/plan.md`를 따릅니다.

## 개발 환경 (FVM)

이 프로젝트는 **FVM으로 Flutter 버전을 고정**합니다 (`.fvmrc`). 컴퓨터 기본 Flutter(3.35.2, 다른 프로젝트용)는 건드리지 않습니다.

- 모든 명령 앞에 `fvm`을 붙입니다: `fvm flutter ...`, `fvm dart ...`
- Flutter 버전을 바꿀 때는 `fvm use <버전>`만 합니다. CI도 `.fvmrc`를 읽습니다.

| 할 일 | 명령 |
|---|---|
| 코드 생성 (freezed, json, drift) | `fvm dart run build_runner build` |
| 코드 생성 (저장할 때마다 자동) | `fvm dart run build_runner watch` |
| 형식 정리 | `fvm dart format lib test` |
| 정적 분석 | `fvm flutter analyze` |
| 테스트 | `fvm flutter test` |
| 디버그 빌드 | `fvm flutter build apk --debug` |

**작업을 마치기 전에** 형식 정리 → 분석 → 테스트가 모두 통과하는지 확인합니다. (CI와 같은 순서)

## 폴더 구조

```
lib/
├── main.dart, app.dart   시작점, 테마와 라우터 연결
├── core/                 여러 계층이 함께 쓰는 도구 (network, database, file, error, router, designsystem)
├── domain/               앱 규칙. 순수 Dart (model, billing, reminder, repository 인터페이스)
├── data/                 데이터 출처 (datasource/local, datasource/remote, dto, mapper, repository 구현)
├── di/                   provider 조립 (어떤 인터페이스에 어떤 구현을 넣을지)
├── notification/         알림 예약
└── feature/              화면 단위 기능 (home, edit, settings, stats)
test/                     lib와 같은 구조
```

**한 화면에서만 쓰면 feature, 여러 곳에서 함께 쓰면 core 또는 domain.**

## 의존 규칙

`test/architecture_test.dart`가 아래 규칙을 검사합니다. 규칙을 어기면 테스트가 실패합니다.

- `domain`은 Flutter, `material_ui`, `riverpod`, `dio`, `drift`, 그리고 `data`, `feature`, `di`를 import하지 않습니다. `core` 중에서는 순수 Dart인 `core/error`(Result, AppException)만 허용합니다. (`freezed_annotation`도 허용)
- `feature`는 `data`를 import하지 않습니다. Repository는 `di`의 provider로 받습니다.
- `feature`끼리는 서로 import하지 않습니다. 화면 이동은 `core/router`가 연결합니다.
- `data`는 `feature`를 import하지 않습니다.
- `notification`은 `feature`, `data`, `di`를 import하지 않습니다. 계산은 domain(`ReminderPlanner`), 연결은 `di/notification_providers.dart`.
- DTO(서버·DB 모양)는 `data` 밖으로 나가지 않습니다. Repository 구현에서 domain 모델로 바꿔서 넘깁니다.

그 밖의 규칙:
- import는 `package:subday/...`로 씁니다 (상대 경로 금지).
- 현재 날짜는 `clockProvider`로 받습니다. `DateTime.now()`를 직접 부르지 않습니다.
- 금액은 `double` 대신 `int`(최소 단위: 원, 센트)로 씁니다.
- Material 위젯은 `package:material_ui/material_ui.dart`로 import합니다. `package:flutter/material.dart`는 3.47부터 deprecated입니다.

## 작업별로 먼저 읽을 가이드

| 작업 | 읽을 문서 |
|---|---|
| 새 API 호출 추가 | `docs/guides/01-core-network.md` → `02-data-layer.md` → `checklists.md` |
| 새 DB 테이블·컬럼 추가 | `02-data-layer.md` → `checklists.md` |
| 모델, 계산 로직, Repository 인터페이스 | `03-domain-model.md` |
| 새 화면 또는 화면 기능 추가 | `04-feature-screen.md` → `checklists.md` |
| 테스트 작성 | `05-testing.md` |
| 전체 구조 설명이 필요할 때 | `docs/architecture.md` |

## 라이브러리 버전 주의

버전은 `pubspec.yaml`에서만 관리합니다. 예전 프로젝트(freezed 2, Riverpod 2)와 문법이 다르니 예전 코드를 그대로 옮기지 않습니다.

- **freezed 4:** 클래스에 `abstract` 또는 `sealed`를 붙입니다. `.when`, `.map` 대신 Dart `switch` 패턴 매칭을 씁니다.
- **Riverpod 3:** `StateNotifier` 대신 `Notifier`/`AsyncNotifier`를 씁니다. (`StateNotifier`는 `legacy.dart`로 밀려남)
- 패키지를 추가할 때는 `fvm flutter pub add <이름>`으로 최신 호환 버전을 받습니다.

## 커밋 메시지

`[태그] 제목` + 빈 줄 + 본문. 태그: `[추가]` `[수정]` `[개선]` `[리팩터]` `[삭제]` `[테스트]` `[문서]` `[설정]` `[완료]`
자세한 규칙은 `docs/commit-convention.md`.

## 참고 (읽기 전용, 코드를 복사하지 않음)

- 안드로이드 SubDay: `/Applications/doc/JMG/android/SubDay/Android` (결제일 계산 규칙, 테스트, decisions 원본)
- 이 저장소의 파일에는 실무 프로젝트의 회사명, 프로젝트명, 코드 속 클래스·파일 이름을 쓰지 않습니다. "실무 프로젝트 A / B"로만 부릅니다.
