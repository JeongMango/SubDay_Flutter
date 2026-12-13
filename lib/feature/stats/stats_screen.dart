import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/feature/stats/stats_providers.dart';
import 'package:subday/feature/stats/stats_state.dart';
import 'package:subday/feature/stats/widgets/month_bar_chart.dart';

/// 통계 화면: 앞으로 12개월 지출 + 구독별 비중
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('통계')),
      body: switch (ref.watch(statsStateProvider)) {
        AsyncData(:final value) when value.isEmpty => const Center(
          child: Text('등록된 구독이 없어요'),
        ),
        AsyncData(:final value) => _StatsContent(state: value),
        AsyncError() => const Center(child: Text('통계를 불러오지 못했어요')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _StatsContent extends StatelessWidget {
  const _StatsContent({required this.state});

  final StatsState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missing = state.missingRates;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('이번 달부터 12개월', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(
          DisplayFormat.won(state.yearTotal),
          key: const Key('stats_year_total'),
          style: theme.textTheme.headlineMedium,
        ),
        Text(
          '한 달 평균 ${DisplayFormat.won(state.monthlyAverage)}',
          style: theme.textTheme.bodyMedium,
        ),
        if (missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${missing.map((c) => c.code).join(', ')} 환율 정보가 없어 합계에서 뺐어요',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: 24),
        MonthBarChart(months: state.months),
        const SizedBox(height: 32),
        Text('구독별 한 달 비용', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        for (final share in state.shares) _ShareTile(share: share),
      ],
    );
  }
}

class _ShareTile extends StatelessWidget {
  const _ShareTile({required this.share});

  final SubscriptionShare share;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final won = share.monthlyWon;
    final percent = (share.ratio * 100).round();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  share.subscription.name,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              Text(
                won == null ? '환율 정보 없음' : '월 ${DisplayFormat.won(won)}',
                style: theme.textTheme.bodyMedium,
              ),
              SizedBox(
                width: 48,
                child: Text(
                  won == null ? '-' : '$percent%',
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: share.ratio,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }
}
