import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subday/app.dart';

void main() {
  testWidgets('앱을 켜면 홈 화면이 보인다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SubDayApp()));
    await tester.pumpAndSettle();

    expect(find.text('SubDay'), findsOneWidget);
    expect(find.text('등록된 구독이 없어요'), findsOneWidget);
  });
}
