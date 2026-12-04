import 'package:material_ui/material_ui.dart';

/// 无标题、无背景的操作区。按钮保留 48 dp 触控区。
class TopicDetailActions extends StatelessWidget
    implements PreferredSizeWidget {
  const TopicDetailActions({
    super.key,
    required this.back,
    required this.search,
    required this.more,
  });

  static const height = 48.0;
  final Widget? back;
  final Widget search;
  final Widget? more;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SizedBox(
      height: height,
      child: Row(
        children: [
          if (back != null) back!,
          const Spacer(),
          search,
          if (more != null) more!,
        ],
      ),
    ),
  );
}

class TopicReadingChrome extends StatelessWidget {
  const TopicReadingChrome({
    super.key,
    required this.actions,
    required this.child,
    this.enabled = true,
  });

  final Widget actions;
  final Widget child;
  final bool enabled;

  /// 只给列表首项留空间。这段空间会随正文滚走，不裁切正文。
  static Widget leadingSpace(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<_TopicReadingScope>();
    return SizedBox(
      height: scope?.enabled == true ? TopicDetailActions.height : 0,
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: enabled,
    left: false,
    right: false,
    bottom: false,
    child: Stack(
      fit: StackFit.expand,
      children: [
        _TopicReadingScope(enabled: enabled, child: child),
        if (enabled) Positioned(top: 0, left: 0, right: 0, child: actions),
      ],
    ),
  );
}

class _TopicReadingScope extends InheritedWidget {
  const _TopicReadingScope({required this.enabled, required super.child});

  final bool enabled;

  @override
  bool updateShouldNotify(_TopicReadingScope oldWidget) =>
      enabled != oldWidget.enabled;
}
