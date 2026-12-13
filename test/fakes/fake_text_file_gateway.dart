import 'package:subday/core/file/text_file_gateway.dart';

/// 기기 파일 창 대신 메모리에 저장하고 정해 둔 내용을 돌려주는 가짜
class FakeTextFileGateway implements TextFileGateway {
  /// 마지막으로 저장한 파일
  String? savedFileName;
  String? savedContent;

  /// [open]이 돌려줄 내용. null이면 사용자가 취소한 것
  String? contentToOpen;

  /// false면 저장 창에서 취소
  bool saveAccepted = true;

  /// 파일 창 자체가 오류를 내는 경우
  bool fail = false;

  @override
  Future<bool> save({required String fileName, required String content}) async {
    if (fail) throw StateError('파일 창 오류');
    if (!saveAccepted) return false;
    savedFileName = fileName;
    savedContent = content;
    return true;
  }

  @override
  Future<String?> open() async {
    if (fail) throw StateError('파일 창 오류');
    return contentToOpen;
  }
}
