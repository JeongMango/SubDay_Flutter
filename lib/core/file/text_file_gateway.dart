import 'dart:convert';

import 'package:file_picker/file_picker.dart';

/// 사용자가 고른 위치에 글자 파일을 저장하고 엽니다.
/// 기기 파일 창을 띄우는 일이라 테스트에서는 가짜로 바꿉니다.
abstract interface class TextFileGateway {
  /// 저장하면 true, 사용자가 취소하면 false
  Future<bool> save({required String fileName, required String content});

  /// 고른 파일의 내용. 사용자가 취소하면 null
  Future<String?> open();
}

/// `file_picker`로 기기 파일 창(안드로이드 SAF)을 엽니다.
/// 앱이 저장소 권한을 받지 않아도 되는 방식입니다.
class FilePickerTextFileGateway implements TextFileGateway {
  const FilePickerTextFileGateway();

  @override
  Future<bool> save({required String fileName, required String content}) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: utf8.encode(content),
      mimeType: 'application/json',
    );
    return uri != null;
  }

  @override
  Future<String?> open() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    return files.single.xFile.readAsString();
  }
}
