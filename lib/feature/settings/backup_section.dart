import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/feature/settings/backup_notifier.dart';

/// 설정 화면의 "백업" 묶음: 내보내기, 가져오기
class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final working = ref.watch(backupNotifierProvider);
    final notifier = ref.read(backupNotifierProvider.notifier);

    Future<void> show(BackupOutcome outcome) async {
      final message = messageOf(outcome);
      if (message == null || !context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text('백업', style: Theme.of(context).textTheme.titleSmall),
        ),
        ListTile(
          key: const Key('settings_export'),
          enabled: !working,
          leading: const Icon(Icons.upload_file_outlined),
          title: const Text('백업 파일로 내보내기'),
          subtitle: const Text('구독 목록을 JSON 파일로 저장해요'),
          onTap: () async => show(await notifier.exportBackup()),
        ),
        ListTile(
          key: const Key('settings_import'),
          enabled: !working,
          leading: const Icon(Icons.download_outlined),
          title: const Text('백업 파일에서 가져오기'),
          subtitle: const Text('지금 목록을 파일 내용으로 바꿔요'),
          onTap: () async => show(
            await notifier.restoreBackup(confirm: () => _confirm(context)),
          ),
        ),
      ],
    );
  }

  /// 결과 안내 문구. 취소는 알리지 않습니다.
  static String? messageOf(BackupOutcome outcome) => switch (outcome) {
    BackupExported(:final count) => '구독 $count개를 내보냈어요',
    BackupRestored(:final count) => '구독 $count개를 가져왔어요',
    BackupCancelled() => null,
    BackupFailed(error: ParseException()) =>
      'SubDay 백업 파일이 아니거나 내용이 손상됐어요. 지금 목록은 그대로예요',
    BackupFailed() => '백업 작업을 하지 못했어요. 다시 시도해 주세요',
  };

  Future<bool> _confirm(BuildContext context) async {
    if (!context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('백업에서 가져올까요?'),
        content: const Text('지금 등록된 구독은 모두 지워지고 파일 내용으로 바뀌어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            key: const Key('backup_confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('가져오기'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}
