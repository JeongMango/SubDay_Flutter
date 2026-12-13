import 'package:subday/core/error/result.dart';

/// 내보낸 백업 파일 한 개
typedef BackupExport = ({String fileName, String content, int count});

/// 구독 목록을 파일로 내보내고, 파일에서 되살립니다.
/// 파일 모양(JSON)은 data 계층이 정하고, 여기서는 글자 덩어리로만 다룹니다.
abstract interface class BackupRepository {
  /// 지금 구독 전체를 백업 파일 내용으로 만듭니다.
  Future<Result<BackupExport>> export();

  /// 파일 내용으로 구독 목록을 통째로 바꾸고, 가져온 개수를 돌려줍니다.
  /// 파일에 잘못된 값이 하나라도 있으면 아무것도 바꾸지 않고 `ParseException`.
  Future<Result<int>> restore(String content);
}
