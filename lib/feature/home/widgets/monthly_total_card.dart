import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/domain/billing/currency_converter.dart';

/// 이번 달 예상 지출
class MonthlyTotalCard extends StatelessWidget {
  const MonthlyTotalCard({super.key, required this.total});

  final KrwTotal total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missing = total.missingRates.map((c) => c.code).join(', ');
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('이번 달 예상 지출', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(
              DisplayFormat.won(total.won),
              style: theme.textTheme.headlineMedium,
            ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '$missing 환율 정보가 없어 합계에서 뺐어요',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
