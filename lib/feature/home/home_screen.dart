import 'package:material_ui/material_ui.dart';

/// 홈 화면. M3에서 HomeNotifier와 HomeState를 붙입니다. 지금은 M0 확인용 빈 화면입니다.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SubDay')),
      body: const Center(child: Text('등록된 구독이 없어요')),
    );
  }
}
