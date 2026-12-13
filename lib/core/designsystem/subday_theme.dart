import 'package:material_ui/material_ui.dart';

/// 앱 테마. 색과 글꼴은 안드로이드 버전의 테마를 옮겨 올 때 여기만 바꿉니다.
abstract final class SubDayTheme {
  static final ThemeData light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFB300)),
  );
}
