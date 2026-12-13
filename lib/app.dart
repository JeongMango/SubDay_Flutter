import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/subday_theme.dart';
import 'package:subday/core/router/app_router.dart';
import 'package:subday/di/notification_providers.dart';

/// 앱 조립 담당. 테마, 라우터, 알림 예약을 연결합니다 (안드로이드 버전의 MainActivity + NavHost).
class SubDayApp extends ConsumerWidget {
  const SubDayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 결제 알림 예약을 앱이 켜져 있는 동안 계속 맞춥니다
    ref.watch(reminderSyncProvider);
    return MaterialApp.router(
      title: 'SubDay',
      theme: SubDayTheme.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
