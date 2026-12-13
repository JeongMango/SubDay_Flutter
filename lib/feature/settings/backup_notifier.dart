import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';

part 'backup_notifier.freezed.dart';

/// 백업 동작 한 번의 결과. 화면이 안내 문구로 바꿉니다.
@freezed
sealed class BackupOutcome with _$BackupOutcome {
  const factory BackupOutcome.exported(int count) = BackupExported;
  const factory BackupOutcome.restored(int count) = BackupRestored;

  /// 파일 창이나 확인 창에서 취소
  const factory BackupOutcome.cancelled() = BackupCancelled;
  const factory BackupOutcome.failed(AppException error) = BackupFailed;
}

/// 내보내기·가져오기 순서를 맡습니다. state는 "작업 중인지" (버튼을 막는 데 씀).
class BackupNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<BackupOutcome> exportBackup() => _run(() async {
    final result = await ref.read(backupRepositoryProvider).export();
    switch (result) {
      case Failure(:final error):
        return BackupOutcome.failed(error);
      case Success(data: final backup):
        final saved = await ref
            .read(textFileGatewayProvider)
            .save(fileName: backup.fileName, content: backup.content);
        return saved
            ? BackupOutcome.exported(backup.count)
            : const BackupOutcome.cancelled();
    }
  });

  /// 파일을 고른 뒤 [confirm]이 true일 때만 지금 목록을 바꿉니다.
  Future<BackupOutcome> restoreBackup({
    required Future<bool> Function() confirm,
  }) => _run(() async {
    final content = await ref.read(textFileGatewayProvider).open();
    if (content == null || !await confirm()) {
      return const BackupOutcome.cancelled();
    }
    return switch (await ref.read(backupRepositoryProvider).restore(content)) {
      Success(data: final count) => BackupOutcome.restored(count),
      Failure(:final error) => BackupOutcome.failed(error),
    };
  });

  Future<BackupOutcome> _run(Future<BackupOutcome> Function() action) async {
    if (state) return const BackupOutcome.cancelled(); // 두 번 누름
    state = true;
    try {
      return await action();
    } on Object catch (e) {
      // 파일 창(플러그인) 오류. Repository 밖이라 여기서 막습니다.
      return BackupOutcome.failed(AppException.unknown(message: e.toString()));
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

final backupNotifierProvider =
    NotifierProvider.autoDispose<BackupNotifier, bool>(BackupNotifier.new);
