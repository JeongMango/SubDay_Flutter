import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/domain/repository/backup_repository.dart';

import 'fake_subscription_repository.dart';

/// 백업 파일 모양은 data 테스트가 검사하므로, 여기서는 "파일 = 구독 이름 목록"으로 단순하게 흉내 냅니다.
/// 가져오면 [subscriptions]의 목록을 바꿔서 홈 화면에 반영되는지 볼 수 있습니다.
class FakeBackupRepository implements BackupRepository {
  FakeBackupRepository(this.subscriptions);

  final FakeSubscriptionRepository subscriptions;

  /// 이 내용을 가져오려 하면 ParseException
  static const brokenContent = 'broken';

  /// true면 다음 내보내기가 DB 오류로 실패
  bool failExport = false;

  @override
  Future<Result<BackupExport>> export() async {
    if (failExport) {
      return const Result.failure(AppException.database(message: '읽기 실패'));
    }
    final items = subscriptions.items;
    return Result.success((
      fileName: 'subday-backup.json',
      content: items.map((s) => s.name).join(','),
      count: items.length,
    ));
  }

  @override
  Future<Result<int>> restore(String content) async {
    if (content == brokenContent) {
      return const Result.failure(AppException.parse(message: '형식 아님'));
    }
    final template = subscriptions.items.first;
    final names = content.split(',');
    subscriptions.replaceAll([
      for (final (i, name) in names.indexed)
        template.copyWith(id: i + 1, name: name),
    ]);
    return Result.success(names.length);
  }
}
