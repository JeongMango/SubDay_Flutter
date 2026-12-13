import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subday/app.dart';

void main() {
  // ProviderScope: 앱 전체에서 Riverpod provider를 쓸 수 있게 하는 시작점 (Hilt의 @HiltAndroidApp 역할)
  runApp(const ProviderScope(child: SubDayApp()));
}
