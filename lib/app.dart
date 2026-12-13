import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/subday_theme.dart';
import 'package:subday/core/router/app_router.dart';

/// 앱 조립 담당. 테마와 라우터만 연결합니다 (안드로이드 버전의 MainActivity + NavHost).
class SubDayApp extends ConsumerWidget {
  const SubDayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'SubDay',
      theme: SubDayTheme.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
