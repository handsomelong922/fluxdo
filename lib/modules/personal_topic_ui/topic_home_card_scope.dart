import 'package:material_ui/material_ui.dart';

/// 仅首页列表和样式预览采用隐藏头像的排版。
class TopicHomeCardScope extends InheritedWidget {
  const TopicHomeCardScope({
    super.key,
    this.hideAvatar = true,
    required super.child,
  });

  final bool hideAvatar;

  static bool hidesAvatar(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TopicHomeCardScope>()
          ?.hideAvatar ??
      false;

  @override
  bool updateShouldNotify(TopicHomeCardScope oldWidget) =>
      hideAvatar != oldWidget.hideAvatar;
}
