import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/domain/billing/currency_converter.dart';
import 'package:subday/domain/time/local_date.dart';

/// 이번 달 예상 지출
class MonthlyTotalCard extends StatelessWidget {
  const MonthlyTotalCard({super.key, required this.total, this.ratesUpdatedAt});

  final KrwTotal total;

  /// 외화를 환산했을 때만 있음
  final DateTime? ratesUpdatedAt;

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
            if (ratesUpdatedAt case final updatedAt?) ...[
              const SizedBox(height: 4),
              Text(
                '환율 ${DisplayFormat.date(LocalDate.fromDateTime(updatedAt.toLocal()))} 기준'
                ' · Rates By Exchange Rate API',
                style: theme.textTheme.bodySmall,
              ),
            ],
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
