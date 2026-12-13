import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 실제 인터넷 없이 Dio 응답을 흉내 냅니다.
/// [respond]가 돌려준 응답을 주거나, 던진 예외를 그대로 Dio에 넘깁니다.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  /// JSON 응답
  static ResponseBody json(String body, {int status = 200}) =>
      ResponseBody.fromString(
        body,
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

/// 가짜 어댑터를 끼운 Dio
Dio fakeDio(FakeHttpAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;

String jsonText(Object value) => jsonEncode(value);
