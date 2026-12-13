import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/feature/stats/stats_state.dart';

/// 12개월 막대그래프. 막대 12개뿐이라 차트 라이브러리 없이 위젯으로 그립니다.
/// 가장 많이 나가는 달은 진한 색으로 표시합니다.
class MonthBarChart extends StatelessWidget {
  const MonthBarChart({required this.months, super.key});

  final List<MonthSpending> months;

  static const _barAreaHeight = 140.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final max = months.fold(0, (m, e) => e.won > m ? e.won : m);

    return SizedBox(
      height: _barAreaHeight + 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final m in months)
            Expanded(
              child: Semantics(
                label: '${m.month.month}월 ${DisplayFormat.won(m.won)}',
                excludeSemantics: true,
                child: Column(
                  key: Key('stats_bar_${m.month}'),
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: max == 0
                          ? 0
                          : (_barAreaHeight * m.won / max).clamp(
                              m.won == 0 ? 0 : 2,
                              _barAreaHeight,
                            ),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: m.won == max && max > 0
                            ? colors.primary
                            : colors.primaryContainer,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${m.month.month}월',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
