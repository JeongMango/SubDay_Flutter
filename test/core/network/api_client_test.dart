import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/network/api_client.dart';

import '../../support/fake_http_adapter.dart';

void main() {
  ApiClient client(ResponseBody Function(RequestOptions o) respond) =>
      ApiClient(fakeDio(FakeHttpAdapter(respond)));

  test('200 JSON 객체는 Map으로 돌려준다', () async {
    final api = client((_) => FakeHttpAdapter.json('{"result":"success"}'));

    expect(await api.getJson('/x'), {'result': 'success'});
  });

  test('JSON 객체가 아니면 ParseException', () async {
    final api = client((_) => FakeHttpAdapter.json('[1, 2, 3]'));

    await expectLater(api.getJson('/x'), throwsA(isA<ParseException>()));
  });

  test('500이면 상태 코드를 담은 ServerException', () async {
    final api = client(
      (_) => FakeHttpAdapter.json('{"error":"oops"}', status: 500),
    );

    await expectLater(
      api.getJson('/x'),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', 500),
      ),
    );
  });

  for (final type in [
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  ]) {
    test('${type.name}이면 NetworkException', () async {
      final api = client(
        (o) => throw DioException(requestOptions: o, type: type),
      );

      await expectLater(api.getJson('/x'), throwsA(isA<NetworkException>()));
    });
  }

  test('쿼리 파라미터와 경로를 그대로 보낸다', () async {
    final adapter = FakeHttpAdapter((_) => FakeHttpAdapter.json('{}'));
    final api = ApiClient(fakeDio(adapter));

    await api.getJson('/v6/latest/USD', queryParameters: {'a': 1});

    expect(adapter.requests.single.path, '/v6/latest/USD');
    expect(adapter.requests.single.queryParameters, {'a': 1});
  });
}
