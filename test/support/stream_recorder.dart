import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Stream이 보낸 값을 모아 둡니다. 동작 → `settle()` → `values` 비교 순서로 씁니다.
///
/// `emitsInOrder`로 바로 검사하면, 첫 조회가 끝나기 전에 저장이 먼저 일어나
/// 첫 값(빈 목록)을 건너뛰는 일이 생깁니다. 동작마다 처리를 기다리면 순서가 고정됩니다.
class StreamRecorder<T> {
  StreamRecorder(Stream<T> stream) {
    final subscription = stream.listen(values.add, onError: errors.add);
    addTearDown(subscription.cancel);
  }

  final values = <T>[];
  final errors = <Object>[];

  /// 지금까지 예약된 비동기 처리(DB 조회, Stream 전달)를 모두 기다립니다.
  Future<void> settle() => pumpEventQueue();
}
