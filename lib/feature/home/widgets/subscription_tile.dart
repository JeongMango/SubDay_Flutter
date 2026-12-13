import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/feature/home/home_state.dart';

/// 구독 한 줄: 이름, 금액·주기, 다음 결제일
class SubscriptionTile extends StatelessWidget {
  const SubscriptionTile({super.key, required this.item, required this.onTap});

  final HomeItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subscription = item.subscription;
    final theme = Theme.of(context);
    final soon = item.daysLeft <= 3;
    return ListTile(
      onTap: onTap,
      title: Text(subscription.name),
      subtitle: Text(
        '${DisplayFormat.cycle(subscription.billingCycle)} '
        '${DisplayFormat.money(subscription.price)}'
        '${item.krwPrice == null ? '' : ' · 약 ${DisplayFormat.won(item.krwPrice!)}'}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            DisplayFormat.dDay(item.daysLeft),
            style: theme.textTheme.titleMedium?.copyWith(
              color: soon ? theme.colorScheme.primary : null,
              fontWeight: soon ? FontWeight.bold : null,
            ),
          ),
          Text(
            DisplayFormat.date(item.nextBillingDate),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
