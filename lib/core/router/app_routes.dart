/// 화면 경로. 화면은 다른 화면을 import하지 않고 이 경로로 이동합니다.
/// (경로만 따로 둔 이유: app_router.dart는 화면들을 import하므로, 화면이 그걸 import하면 순환 참조)
abstract final class AppRoutes {
  static const home = '/';

  /// 등록과 수정은 한 화면. 새 구독은 id 0
  static const editPattern = '/edit/:id';
  static const editNew = '/edit/0';
  static String edit(int id) => '/edit/$id';

  static const settings = '/settings';
  static const stats = '/stats';
}
