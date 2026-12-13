import 'dart:convert';
import 'dart:io';

/// test/fixtures/ 의 파일 내용 (실제 API 응답을 저장한 것)
String fixtureText(String name) =>
    File('test/fixtures/$name').readAsStringSync();

Map<String, Object?> fixtureJson(String name) =>
    jsonDecode(fixtureText(name)) as Map<String, Object?>;
