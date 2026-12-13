import 'dart:convert';

import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/data/datasource/local/subscription_local_datasource.dart';
import 'package:subday/data/dto/backup_dto.dart';
import 'package:subday/data/mapper/backup_mapper.dart';
import 'package:subday/data/mapper/subscription_mapper.dart';
import 'package:subday/data/repository/repository_guard.dart';
import 'package:subday/domain/repository/backup_repository.dart';
import 'package:subday/domain/time/clock.dart';

/// 백업 파일 ↔ 구독 테이블.
/// 가져오기는 "전부 검사 → 한 트랜잭션으로 교체" 순서라, 파일이 잘못됐으면 지금 목록이 그대로 남습니다.
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(this._local, this._clock);

  final SubscriptionLocalDataSource _local;
  final Clock _clock;

  /// 이 앱이 만드는 파일 모양 번호. 이보다 큰 번호(새 버전 앱이 만든 파일)는 읽지 않습니다.
  static const formatVersion = 1;

  @override
  Future<Result<BackupExport>> export() => guard(() async {
    final subscriptions = [
      for (final row in await _local.findAll()) row.toDomain(),
    ];
    final now = _clock.now();
    final dto = BackupDto(
      formatVersion: formatVersion,
      exportedAt: now.toIso8601String(),
      subscriptions: [for (final s in subscriptions) s.toBackupDto()],
    );
    return (
      fileName: 'subday-backup-${_clock.today()}.json',
      // 사람이 열어 봐도 읽히게 들여쓰기
      content: const JsonEncoder.withIndent('  ').convert(dto.toJson()),
      count: subscriptions.length,
    );
  }, otherwise: _database);

  @override
  Future<Result<int>> restore(String content) => guard(() async {
    final dto = _parse(content);
    if (dto.formatVersion > formatVersion) {
      throw AppException.parse(
        message: '더 새로운 앱에서 만든 파일 (v${dto.formatVersion})',
      );
    }
    // 모두 바꿔 본 뒤에야 DB를 건드립니다
    final subscriptions = [for (final s in dto.subscriptions) s.toDomain()];
    await _local.replaceAll([for (final s in subscriptions) s.toCompanion()]);
    return subscriptions.length;
  }, otherwise: _database);

  BackupDto _parse(String content) {
    try {
      return BackupDto.fromJson(jsonDecode(content) as Map<String, Object?>);
    } on Object catch (e) {
      // JSON이 아니거나, 키가 없거나, 타입이 다름
      throw AppException.parse(message: 'SubDay 백업 파일이 아님: $e');
    }
  }
}

AppException _database(Object e) =>
    AppException.database(message: e.toString());
