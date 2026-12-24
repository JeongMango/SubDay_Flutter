// 계층 의존 규칙 검사.
//
// 안드로이드 버전은 멀티 모듈이라 규칙을 어기면 컴파일 에러가 났습니다.
// Dart는 폴더 경계를 강제하지 않으므로, lib/ 아래 파일의 import 문을 읽어서
// 규칙을 어긴 import가 있으면 테스트를 실패시킵니다. (`docs/architecture.md`의 의존 규칙과 같은 내용)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final files = _dartFilesUnder('lib');

  // domain과 core/error가 import하면 안 되는 것
  const notPureDart = [
    'package:flutter/',
    'package:material_ui/',
    'package:flutter_riverpod/',
    'package:dio/',
    'package:drift/',
  ];

  group('domain은 순수 Dart다', () {
    const forbidden = [
      ...notPureDart,
      'package:subday/data/',
      'package:subday/di/',
      'package:subday/feature/',
    ];

    test('domain은 Flutter, 통신, DB, 다른 계층을 import하지 않는다', () {
      final violations = _violations(
        files.where((f) => f.layer == 'domain'),
        (import, _) =>
            forbidden.any(import.startsWith) ||
            // core 중에서는 순수 Dart인 core/error(Result, AppException)만 허용
            (import.startsWith('package:subday/core/') &&
                !import.startsWith('package:subday/core/error/')),
      );
      expect(violations, isEmpty, reason: violations.join('\n'));
    });

    test('core/error도 순수 Dart다 (domain이 쓰므로)', () {
      final violations = _violations(
        files.where((f) => f.path.startsWith('lib/core/error/')),
        (import, _) =>
            notPureDart.any(import.startsWith) ||
            (import.startsWith('package:subday/') &&
                !import.startsWith('package:subday/core/error/')),
      );
      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });

  test('feature는 data를 직접 import하지 않는다 (di의 provider를 씀)', () {
    final violations = _violations(
      files.where((f) => f.layer == 'feature'),
      (import, _) => import.startsWith('package:subday/data/'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('feature끼리는 서로 import하지 않는다 (화면 이동은 core/router)', () {
    final violations = _violations(files.where((f) => f.layer == 'feature'), (
      import,
      file,
    ) {
      const prefix = 'package:subday/feature/';
      if (!import.startsWith(prefix)) return false;
      final target = import.substring(prefix.length).split('/').first;
      return target != file.feature;
    });
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('data는 feature를 import하지 않는다', () {
    final violations = _violations(
      files.where((f) => f.layer == 'data'),
      (import, _) => import.startsWith('package:subday/feature/'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('notification은 feature와 data를 import하지 않는다 (domain 계산 + 플러그인만)', () {
    final violations = _violations(
      files.where((f) => f.layer == 'notification'),
      (import, _) =>
          import.startsWith('package:subday/feature/') ||
          import.startsWith('package:subday/data/') ||
          import.startsWith('package:subday/di/'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('import는 package:subday/로 쓴다 (상대 경로 금지)', () {
    final violations = _violations(
      files,
      (import, _) => !import.contains(':') && import.endsWith('.dart'),
    );
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}

class _SourceFile {
  _SourceFile(this.path, this.imports);

  /// 예: lib/feature/home/home_screen.dart
  final String path;
  final List<String> imports;

  List<String> get _segments => path.split('/');

  /// lib 바로 아래 폴더 이름 (core, domain, data, di, feature ...)
  String get layer => _segments.length > 2 ? _segments[1] : '';

  /// feature 아래 폴더 이름 (home, edit ...)
  String get feature => _segments.length > 3 ? _segments[2] : '';
}

final _importPattern = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');

List<_SourceFile> _dartFilesUnder(String dir) {
  return Directory(dir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      // 생성 파일은 규칙 대상이 아님
      .where((f) => !f.path.endsWith('.g.dart'))
      .where((f) => !f.path.endsWith('.freezed.dart'))
      .map((f) {
        final imports = f
            .readAsLinesSync()
            .map((line) => _importPattern.firstMatch(line)?.group(1))
            .whereType<String>()
            .toList();
        return _SourceFile(f.path.replaceAll(r'\', '/'), imports);
      })
      .toList();
}

List<String> _violations(
  Iterable<_SourceFile> files,
  bool Function(String import, _SourceFile file) isViolation,
) {
  return [
    for (final file in files)
      for (final import in file.imports)
        if (isViolation(import, file)) '${file.path} → $import',
  ];
}
