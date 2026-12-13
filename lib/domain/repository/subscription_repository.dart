import 'package:subday/core/error/result.dart';
import 'package:subday/domain/model/subscription.dart';

/// 구독 저장소 약속. 구현은 data 계층(Drift)에 있고, 테스트에서는 Fake로 바꿔 끼웁니다.
/// domain 모델만 주고받습니다. DB 모양은 여기서 보이지 않습니다.
abstract interface class SubscriptionRepository {
  /// 저장된 구독 전체. 저장·삭제하면 새 목록이 다시 흘러나옵니다.
  /// 실패하면 Stream이 `AppException`을 에러로 보냅니다.
  Stream<List<Subscription>> watchSubscriptions();

  /// 없으면 `Success(null)`
  Future<Result<Subscription?>> getSubscription(int id);

  /// id가 0이면 새로 추가, 아니면 수정. 저장된 id를 돌려줍니다.
  Future<Result<int>> saveSubscription(Subscription subscription);

  Future<Result<void>> deleteSubscription(int id);
}
