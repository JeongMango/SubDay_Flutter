import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subday/core/router/app_routes.dart';
import 'package:subday/feature/edit/edit_screen.dart';
import 'package:subday/feature/home/home_screen.dart';
import 'package:subday/feature/settings/settings_screen.dart';
import 'package:subday/feature/stats/stats_screen.dart';

/// 경로와 화면을 연결합니다. feature끼리는 서로 모르고, 여기서만 이어집니다.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.editPattern,
        builder: (context, state) => EditScreen(
          subscriptionId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.stats,
        builder: (context, state) => const StatsScreen(),
      ),
    ],
  );
});
