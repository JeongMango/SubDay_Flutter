import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/designsystem/format/display_format.dart';
import 'package:subday/di/notification_providers.dart';
import 'package:subday/domain/model/notification_settings.dart';
import 'package:subday/domain/time/local_time.dart';
import 'package:subday/feature/settings/backup_section.dart';
import 'package:subday/feature/settings/settings_notifier.dart';

/// 설정 화면: 결제 알림 켜기/끄기, 며칠 전, 몇 시
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: switch (ref.watch(settingsNotifierProvider)) {
        AsyncData(:final value) => _SettingsContent(settings: value),
        AsyncError() => const Center(child: Text('설정을 불러오지 못했어요')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _SettingsContent extends ConsumerWidget {
  const _SettingsContent({required this.settings});

  final NotificationSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final theme = Theme.of(context);

    Future<void> save(Future<bool> saving) async {
      if (await saving || !context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('설정을 저장하지 못했어요')));
    }

    return ListView(
      children: [
        SwitchListTile(
          key: const Key('settings_enabled'),
          title: const Text('결제 알림'),
          subtitle: const Text('결제일이 다가오면 알려 드려요'),
          value: settings.enabled,
          onChanged: (value) => save(notifier.setEnabled(value)),
        ),
        if (settings.enabled) ...[
          const _PermissionNotice(),
          ListTile(
            title: const Text('알림 받을 날'),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final days in NotificationSettings.daysBeforeOptions)
                    ChoiceChip(
                      key: Key('settings_days_$days'),
                      label: Text(DisplayFormat.daysBefore(days)),
                      selected: settings.daysBefore == days,
                      onSelected: (_) => save(notifier.setDaysBefore(days)),
                    ),
                ],
              ),
            ),
          ),
          ListTile(
            key: const Key('settings_time'),
            title: const Text('알림 시각'),
            trailing: Text(
              DisplayFormat.time(settings.time),
              style: theme.textTheme.bodyLarge,
            ),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: settings.time.hour,
                  minute: settings.time.minute,
                ),
              );
              if (picked == null) return;
              await save(
                notifier.setTime(LocalTime(picked.hour, picked.minute)),
              );
            },
          ),
        ],
        const Divider(height: 32),
        const BackupSection(),
      ],
    );
  }
}

/// 알림 권한이 없을 때만 보이는 안내
class _PermissionNotice extends ConsumerWidget {
  const _PermissionNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permitted = ref.watch(notificationPermissionProvider).value ?? true;
    if (permitted) return const SizedBox.shrink();

    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const Key('settings_permission_notice'),
      color: colors.errorContainer,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: const Text('알림 권한이 꺼져 있어요'),
        subtitle: const Text('권한이 없으면 결제 알림이 오지 않아요'),
        trailing: TextButton(
          onPressed: () async {
            final granted = await ref
                .read(notificationSchedulerProvider)
                .requestPermission();
            ref.invalidate(notificationPermissionProvider);
            if (granted || !context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('기기 설정 > 앱 > SubDay에서 알림을 켜 주세요')),
            );
          },
          child: const Text('허용'),
        ),
      ),
    );
  }
}
