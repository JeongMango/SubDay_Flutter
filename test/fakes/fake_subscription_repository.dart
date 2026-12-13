import 'dart:async';

import 'package:subday/core/error/app_exception.dart';
import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/subscription.dart';
import 'package:subday/domain/repository/subscription_repository.dart';

/// 메모리에 저장하는 가짜 저장소. "저장했더니 목록에 나오나"를 확인할 때 씁니다.
class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository([List<Subscription> initial = const []]) {
    for (final s in initial) {
      _items[s.id] = s;
      if (s.id >= _nextId) _nextId = s.id + 1;
    }
  }

  final _items = <int, Subscription>{};
  final _changes = StreamController<List<Subscription>>.broadcast();
  var _nextId = 1;

  /// true면 다음 저장·삭제가 실패합니다
  bool failNextWrite = false;

  /// true면 조회가 실패합니다
  bool failReads = false;

  int saveCount = 0;

  List<Subscription> get items => List.unmodifiable(_items.values);

  @override
  Stream<List<Subscription>> watchSubscriptions() async* {
    if (failReads) throw const AppException.database(message: '읽기 실패');
    yield items;
    yield* _changes.stream;
  }

  @override
  Future<Result<Subscription?>> getSubscription(int id) async {
    if (failReads) {
      return const Result.failure(AppException.database(message: '읽기 실패'));
    }
    return Result.success(_items[id]);
  }

  @override
  Future<Result<int>> saveSubscription(Subscription subscription) async {
    if (_consumeFailure()) {
      return const Result.failure(AppException.database(message: '쓰기 실패'));
    }
    final id = subscription.id == 0 ? _nextId++ : subscription.id;
    _items[id] = subscription.copyWith(id: id);
    saveCount++;
    _changes.add(items);
    return Result.success(id);
  }

  @override
  Future<Result<void>> deleteSubscription(int id) async {
    if (_consumeFailure()) {
      return const Result.failure(AppException.database(message: '쓰기 실패'));
    }
    _items.remove(id);
    _changes.add(items);
    return const Result.success(null);
  }

  /// 백업 가져오기 흉내: 목록을 통째로 바꿈
  void replaceAll(List<Subscription> subscriptions) {
    _items
      ..clear()
      ..addEntries(subscriptions.map((s) => MapEntry(s.id, s)));
    _changes.add(items);
  }

  bool _consumeFailure() {
    final fail = failNextWrite;
    failNextWrite = false;
    return fail;
  }
}
