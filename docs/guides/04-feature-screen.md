# 04. 화면 (feature/)

> 언제 읽나: 새 화면을 만들거나, 화면에 버튼·입력·목록을 추가할 때.
> 순서표: [checklists.md](checklists.md) "새 화면 추가"

## 1. 한 줄 요약

**화면 하나 = Screen + Notifier + State 한 세트.** 화면은 그리기만 하고, 판단은 Notifier가 합니다.

```
feature/home/
├── home_screen.dart      그리기만 (ConsumerWidget). 상태를 읽고, 사용자 행동을 Notifier에 알림
├── home_notifier.dart    계산, 검증, Repository 호출. State를 바꿈
├── home_state.dart       화면이 가질 수 있는 상태 (freezed)
└── widgets/              이 화면에서만 쓰는 위젯 (여러 화면이 쓰면 core/designsystem)
```

안드로이드 버전과 대응: `HomeScreen`(Screen) / `HomeNotifier`(ViewModel) / `HomeState`(UiState)

## 2. 데이터는 아래로, 이벤트는 위로

```
조회:   Repository ──Stream──▶ Notifier ──State──▶ Screen
저장:   Screen ──onSaveTap()──▶ Notifier ──save()──▶ Repository
                                 ◀──Result──┘
        Screen ◀──State(isDone)──┘
```

- Screen은 Repository를 직접 부르지 않습니다. 항상 Notifier를 거칩니다.
- Screen 안에 `if (name.isEmpty)` 같은 검증을 두지 않습니다. Notifier가 검증하고 결과를 State에 담습니다.

## 3. State는 두 종류

### 조회 화면: `AsyncValue` + freezed 화면 모델

Riverpod의 `AsyncValue`가 이미 `loading / data / error` 세 갈래입니다. 같은 걸 또 만들지 않습니다.

```dart
// home_state.dart
@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    required List<SubscriptionItem> items,   // 다음 결제일 가까운 순
    required int monthlyTotalKrw,
  }) = _HomeState;
}

// home_notifier.dart
class HomeNotifier extends StreamNotifier<HomeState> {
  @override
  Stream<HomeState> build() {
    final today = ref.watch(clockProvider).today();
    return ref.watch(subscriptionRepositoryProvider)
        .watchSubscriptions()
        .map((subs) => HomeState.from(subs, today: today));
  }
}

final homeNotifierProvider =
    StreamNotifierProvider<HomeNotifier, HomeState>(HomeNotifier.new);

// home_screen.dart
switch (ref.watch(homeNotifierProvider)) {
  AsyncData(:final value) => SubscriptionList(state: value),
  AsyncError(:final error) => ErrorView(error: error),
  _ => const LoadingView(),
}
```

### 입력 화면: `Notifier` + freezed State

```dart
@freezed
abstract class EditState with _$EditState {
  const factory EditState({
    @Default('') String name,          // 입력값은 글자 그대로 (안드로이드 decisions 22번)
    @Default('') String amountText,
    @Default(BillingCycle.monthly) BillingCycle cycle,
    EditError? error,                  // 검증 실패 이유 (sealed)
    @Default(false) bool isSaving,
    @Default(false) bool isDone,       // true가 되면 화면이 뒤로 감
  }) = _EditState;
}

class EditNotifier extends Notifier<EditState> {
  @override
  EditState build() => const EditState();

  void onNameChanged(String value) => state = state.copyWith(name: value, error: null);

  Future<void> onSaveTap() async {
    final subscription = EditValidator.validate(state);   // 실패하면 error 상태로
    ...
    state = state.copyWith(isSaving: true);
    final result = await ref.read(subscriptionRepositoryProvider).saveSubscription(subscription);
    if (!ref.mounted) return;          // Riverpod 3: 기다리는 사이 화면이 닫혔으면 멈춤
    state = switch (result) {
      Success() => state.copyWith(isSaving: false, isDone: true),
      Failure(:final error) => state.copyWith(isSaving: false, error: EditError.saveFailed(error)),
    };
  }
}
```

- `isLoading`과 `errorMessage`를 따로 들면 "로딩 중인데 에러" 같은 조합이 생깁니다. 조회 화면은 `AsyncValue`로, 입력 화면은 동작 단위 플래그(`isSaving`)와 sealed `error`로 나눕니다.
- 에러는 문자열 대신 종류(sealed)로 담고, 화면에서 문구를 고릅니다.

## 4. Screen 작성 규칙

- `ConsumerWidget`을 기본으로 씁니다. 컨트롤러(TextEditingController 등)가 필요할 때만 `ConsumerStatefulWidget`.
- `ref.watch`는 build 안에서, 버튼 콜백에서는 `ref.read(provider.notifier).onXxxTap()`.
- 한 번만 일어나는 일(뒤로 가기, 스낵바)은 `ref.listen`으로 처리합니다.
- 위젯이 길어지면 `widgets/`로 나누고, State 값만 파라미터로 받게 합니다 (Provider를 모르는 위젯 = 테스트와 미리보기가 쉬움).
- Material 위젯은 `package:material_ui/material_ui.dart`에서 import합니다.

## 5. 화면 이동

- 경로는 `core/router/app_router.dart`의 `AppRoutes`에 추가합니다.
- 다른 feature의 Screen을 직접 import하지 않습니다. `context.go(AppRoutes.edit(id))`처럼 경로로 이동합니다.
- 등록과 수정은 한 화면, 경로에 id를 담습니다 (`/edit/new`, `/edit/3`). 안드로이드 decisions 21번과 같음.

## 6. 문구

- 화면 문구는 한국어로, 짧게 씁니다. 지금은 위젯 안에 직접 씁니다. 다국어가 필요해지면 `intl`로 옮깁니다.
