# SubDay Flutter 기획서

> [안드로이드 버전 SubDay](https://github.com/JeongMango/Subscription-Payday_Android)의 기획서를 Flutter에 맞게 옮긴 문서입니다.
> 작성일: 2026-12-13

## 1. 목적

- 안드로이드 SubDay와 같은 앱을 Flutter로 만듭니다.
- 실무 Flutter 프로젝트 두 개의 장점을 합친 구조를 보여 줍니다.
  - 실무 프로젝트 A: DataSource 계층으로 통신 분리
  - 실무 프로젝트 B: freezed 불변 모델, JSON을 `fromJson`으로 받기
- 두 장점을 보여 주려면 **서버와 통신하는 기능이 필요**합니다. 안드로이드 버전은 서버가 없는 앱이라, 2차 기능이던 **환율 환산을 첫 출시 버전에 넣습니다.**

## 2. 기능 범위

### 첫 출시 버전 (MVP)
1. 구독 등록·수정·삭제: 이름, 금액, 통화(KRW 기본, USD 등), 결제 주기(주·월·년), 첫 결제일, 무료 체험 종료일(선택), 메모
2. 홈 화면: 다음 결제가 가까운 순으로 목록, 이번 달 예상 지출 합계(원화)
3. **환율 환산:** 해외 통화 구독을 원화로 표시. 공개 환율 API 호출, 마지막 환율을 로컬에 캐시해서 오프라인에서도 표시
4. 결제일 알림: 결제 N일 전(0, 1, 3, 7일) 지정한 시각에 알림, 무료 체험 종료 전 알림
5. 설정: 기본 알림 일수, 알림 시각, 알림 켜기·끄기

### 출시 후
- JSON 백업·복원 (freezed `toJson`/`fromJson` 왕복)
- 월·연 통계 차트, 홈 위젯, 해지한 구독 보관함

## 3. 기술 스택

| 영역 | 선택 | 안드로이드 버전 |
|---|---|---|
| Flutter | 3.50.3 (FVM으로 고정) | AGP 8.13 |
| UI | `material_ui` (Material 3) | Compose + Material 3 |
| 상태·DI | Riverpod 3 (`Notifier`, `StreamNotifier`) | ViewModel + StateFlow, Hilt |
| 불변 모델·JSON | freezed 4 + json_serializable | data class |
| 로컬 DB | Drift (SQLite) | Room |
| 설정 저장 | shared_preferences | DataStore |
| 통신 | Dio | (없음) |
| 알림 | flutter_local_notifications | WorkManager |
| 화면 이동 | go_router | Navigation Compose |
| 테스트 | flutter_test, Fake Repository, Drift 메모리 DB | JUnit, Turbine, Robolectric |
| CI/CD | GitHub Actions | 같음 |

패키지는 해당 마일스톤에서 추가합니다. (M0에는 Riverpod, freezed, json, go_router, material_ui만)

## 4. 구조

`CLAUDE.md`의 폴더 구조와 의존 규칙, `docs/architecture.md`를 봅니다.

## 5. 결제일 계산 규칙 (테스트 명세)

안드로이드 버전과 같습니다. 이 표가 곧 `BillingCalculator` 테스트 목록입니다.

| # | 상황 | 기대 결과 |
|---|---|---|
| 1 | 월 결제, 첫 결제 1/15, 오늘 3/10 | 다음 결제 3/15 |
| 2 | 월 결제, 첫 결제 1/15, 오늘 3/15 | 오늘이 결제일 (3/15) |
| 3 | 월 결제, 첫 결제 1/31, 2월(평년) | 2/28 (말일로 보정) |
| 4 | 월 결제, 첫 결제 1/31, 2월(윤년) | 2/29 |
| 5 | 3번 다음 달인 3월 | 3/31 (보정 후에도 원래 기준일 31일을 유지) |
| 6 | 연 결제, 첫 결제 2/29 (윤년), 다음 해 | 2/28 |
| 7 | 주 결제, 첫 결제 월요일 | 다음 월요일 |
| 8 | 첫 결제일이 미래 | 다음 결제 = 첫 결제일 |
| 9 | 알림 3일 전, 다음 결제까지 2일 남음 | 이번 회차 알림은 건너뛰고 다음 회차로 예약 |
| 10 | 무료 체험 종료일이 있음 | 체험 종료일이 첫 결제일 |
| 11 | 월 환산: 연 120,000원 | 10,000원 |
| 12 | 월 환산: 주 10,000원 | 10,000 × 52 / 12, 원 단위 반올림 |
| 13 | 이번 달 예상 지출 | 이번 달 안에 실제로 결제일이 있는 것만 합산 (주 결제는 횟수만큼) |
| 14 | 환율 환산: $20, 1달러 1,400원 | 28,000원 |
| 15 | 환율 환산: 환율 정보 없음 | 원화 합계에서 빼고 "환율 정보 없음" 표시 |

테스트에는 이 표 외에 세부 경우(9-1, 12-1, 13-1, 14-1 등)와 `LocalDate` 테스트가 더 있습니다.

## 6. 마일스톤

| 단계 | 할 일 | 완료 기준 |
|---|---|---|
| **M0** 세팅 | FVM, 프로젝트 생성, 린트, 폴더 규칙, 의존 규칙 테스트, CI, 문서 | 빈 앱에서 analyze, test, 디버그 빌드 통과. GitHub CI 초록불 |
| **M1** 도메인 | freezed domain 모델, `Money`, `BillingCalculator`, `ReminderPlanner`, `Clock` | 5장 표 테스트 전부 통과 |
| **M2** 데이터 (로컬) | Drift 테이블, Local DataSource, mapper, `Result`, `AppException`, Repository 구현, di | 저장 후 Stream으로 다시 조회됨, Repository 테스트 |
| **M3** 화면 | 홈, 등록·수정 화면, Notifier 테스트 | 등록 → 홈 표시 → 수정 → 삭제가 실제 기기에서 동작 |
| **M4** 통신 | Dio, ApiClient, 환율 Remote DataSource, DTO, 캐시 | 해외 통화 구독이 원화로 표시됨, 오프라인에서도 캐시로 표시 |
| **M5** 알림·설정 | 로컬 알림 예약, 권한, 설정 화면 | 결제 N일 전 알림이 실제로 옴, 재부팅 후에도 유지 |
| **M6** 출시 준비·CD | 아이콘, 서명, 태그로 Play 내부 테스트 업로드 | `git tag`만으로 배포됨 |
| **M7** 확장 | JSON 백업·복원, 통계 | 내보낸 파일을 가져오면 똑같이 복원됨 |

마일스톤마다 ① 할 일과 이유 설명 → ② 구현 → ③ 테스트 → ④ 완료 기준 확인 → ⑤ "블로그 글감" 정리 순서로 진행합니다.

## 7. 블로그 글감

1. 실무 프로젝트 두 개의 구조를 비교하고 장점만 합치기 (M0)
2. freezed 2 → 4, Riverpod 2 → 3에서 바뀐 것 (M0~M3)
3. Dart에서 계층 의존 규칙을 테스트로 강제하기 (M0)
4. DTO와 domain 모델을 나누면 무엇이 좋아지나 (M2, M4)
5. 같은 앱을 Compose와 Flutter로 만들어 보고 비교하기 (M3)
6. 알림: WorkManager 매일 실행 vs 미리 예약 후 통째로 다시 맞추기 (M5)
7. 백업 파일 모양을 오래 지키는 법: 별도 DTO, format_version, fixture 테스트 (M7)
