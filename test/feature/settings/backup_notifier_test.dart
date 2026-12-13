import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/di/core_providers.dart';
import 'package:subday/di/repository_providers.dart';
import 'package:subday/domain/model/billing_cycle.dart';
import 'package:subday/domain/model/money.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/time/local_date.dart';
import 'package:subday/feature/settings/backup_notifier.dart';
import 'package:subday/feature/settings/backup_section.dart';

import '../../fakes/fake_backup_repository.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/fake_text_file_gateway.dart';

void main() {
  late FakeSubscriptionRepository subscriptions;
  late FakeBackupRepository backup;
  late FakeTextFileGateway files;

  setUp(() {
    subscriptions = FakeSubscriptionRepository([
      _sub(1, '넷플릭스'),
      _sub(2, '유튜브'),
    ]);
    backup = FakeBackupRepository(subscriptions);
    files = FakeTextFileGateway();
  });

  BackupNotifier notifier() {
    final c = ProviderContainer.test(
      overrides: [
        backupRepositoryProvider.overrideWithValue(backup),
        textFileGatewayProvider.overrideWithValue(files),
      ],
    );
    c.listen(backupNotifierProvider, (_, _) {}); // autoDispose라 살려 둠
    return c.read(backupNotifierProvider.notifier);
  }

  group('내보내기', () {
    test('만든 파일을 저장하고 개수를 알려 준다', () async {
      final outcome = await notifier().exportBackup();

      expect(outcome, const BackupOutcome.exported(2));
      expect(files.savedFileName, 'subday-backup.json');
      expect(files.savedContent, '넷플릭스,유튜브');
    });

    test('저장 창에서 취소하면 cancelled', () async {
      files.saveAccepted = false;

      expect(await notifier().exportBackup(), const BackupOutcome.cancelled());
    });

    test('목록을 못 읽으면 파일 창을 띄우지 않고 failed', () async {
      backup.failExport = true;

      final outcome = await notifier().exportBackup();

      expect(outcome, isA<BackupFailed>());
      expect(files.savedContent, isNull);
    });

    test('파일 창 오류도 앱을 멈추지 않고 failed(unknown)', () async {
      files.fail = true;

      final outcome = await notifier().exportBackup();

      expect(
        outcome,
        isA<BackupFailed>().having(
          (f) => f.error,
          'error',
          isA<UnknownException>(),
        ),
      );
    });
  });

  group('가져오기', () {
    test('파일을 고르고 확인하면 목록이 바뀐다', () async {
      files.contentToOpen = '티빙,왓챠,웨이브';

      final outcome = await notifier().restoreBackup(confirm: () async => true);

      expect(outcome, const BackupOutcome.restored(3));
      expect(subscriptions.items.map((s) => s.name), ['티빙', '왓챠', '웨이브']);
    });

    test('확인 창에서 취소하면 아무것도 바꾸지 않는다', () async {
      files.contentToOpen = '티빙';

      final outcome = await notifier().restoreBackup(
        confirm: () async => false,
      );

      expect(outcome, const BackupOutcome.cancelled());
      expect(subscriptions.items, hasLength(2));
    });

    test('파일 창에서 취소하면 확인 창도 띄우지 않는다', () async {
      var asked = false;

      final outcome = await notifier().restoreBackup(
        confirm: () async => asked = true,
      );

      expect(outcome, const BackupOutcome.cancelled());
      expect(asked, isFalse);
    });

    test('잘못된 파일이면 failed(parse)', () async {
      files.contentToOpen = FakeBackupRepository.brokenContent;

      final outcome = await notifier().restoreBackup(confirm: () async => true);

      expect(
        outcome,
        isA<BackupFailed>().having(
          (f) => f.error,
          'error',
          isA<ParseException>(),
        ),
      );
      expect(subscriptions.items, hasLength(2));
    });
  });

  test('결과 안내 문구', () {
    expect(
      BackupSection.messageOf(const BackupOutcome.exported(3)),
      '구독 3개를 내보냈어요',
    );
    expect(
      BackupSection.messageOf(const BackupOutcome.restored(1)),
      '구독 1개를 가져왔어요',
    );
    expect(BackupSection.messageOf(const BackupOutcome.cancelled()), isNull);
    expect(
      BackupSection.messageOf(
        const BackupOutcome.failed(AppException.parse(message: 'x')),
      ),
      contains('지금 목록은 그대로예요'),
    );
    expect(
      BackupSection.messageOf(
        const BackupOutcome.failed(AppException.network()),
      ),
      '백업 작업을 하지 못했어요. 다시 시도해 주세요',
    );
  });
}

Subscription _sub(int id, String name) => Subscription(
  id: id,
  name: name,
  price: Money.krw(10000),
  billingCycle: BillingCycle.monthly,
  firstBillingDate: LocalDate(2026, 1, 15),
);
