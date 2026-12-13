import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/router/app_routes.dart';
import 'package:subday/feature/home/home_providers.dart';
import 'package:subday/feature/home/home_state.dart';
import 'package:subday/feature/home/widgets/monthly_total_card.dart';
import 'package:subday/feature/home/widgets/subscription_tile.dart';

/// 홈 화면: 다음 결제가 가까운 순 목록 + 이번 달 예상 지출
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SubDay'),
        actions: [
          IconButton(
            key: const Key('home_stats'),
            tooltip: '통계',
            icon: const Icon(Icons.bar_chart_outlined),
            onPressed: () => context.push(AppRoutes.stats),
          ),
          IconButton(
            key: const Key('home_settings'),
            tooltip: '설정',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.editNew),
        icon: const Icon(Icons.add),
        label: const Text('구독 추가'),
      ),
      body: switch (ref.watch(homeStateProvider)) {
        AsyncData(:final value) => _HomeContent(state: value),
        AsyncError() => const _Message(
          title: '목록을 불러오지 못했어요',
          body: '앱을 다시 열어 주세요',
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty) {
      return const _Message(
        title: '등록된 구독이 없어요',
        body: '아래 버튼으로 첫 구독을 추가해 보세요',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96), // FAB에 가리지 않게
      children: [
        MonthlyTotalCard(
          total: state.monthlyTotal,
          ratesUpdatedAt: state.ratesUpdatedAt,
        ),
        for (final item in state.items)
          SubscriptionTile(
            item: item,
            onTap: () => context.push(AppRoutes.edit(item.subscription.id)),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(body, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
