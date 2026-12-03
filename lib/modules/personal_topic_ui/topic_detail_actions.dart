import 'package:material_ui/material_ui.dart';

/// 无标题、无背景的操作区。按钮保留 48 dp 触控区，内容不压在按钮下。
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
