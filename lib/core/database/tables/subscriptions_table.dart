import 'package:drift/drift.dart';

/// 구독 테이블. 이 모양은 data 계층 밖으로 나가지 않습니다 (mapper가 domain 모델로 바꿈).
///
/// - 날짜는 `2026-03-15` 문자열: 시간대 영향을 받지 않고, 문자열 정렬 = 날짜 정렬
/// - 결제 주기와 통화는 이름(`monthly`, `KRW`): enum 순서를 바꿔도 데이터가 깨지지 않음
@DataClassName('SubscriptionRow')
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// 최소 단위 금액 (원, 센트)
  IntColumn get amountMinor => integer()();
  TextColumn get currencyCode => text().withLength(min: 3, max: 3)();
  TextColumn get billingCycle => text()();
  TextColumn get firstBillingDate => text()();
  TextColumn get freeTrialEndDate => text().nullable()();
  TextColumn get memo => text().withDefault(const Constant(''))();
}
