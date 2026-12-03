import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// 复用卡片的点击识别器；滚动、长按和卡片内控件仍有自己的优先级。
class TopicTapRegion extends StatefulWidget {
  const TopicTapRegion({
    super.key,
    required this.bottomGap,
    required this.onOpen,
    required this.onPreview,
    required this.builder,
  });

  final double bottomGap;
  final VoidCallback onOpen;
  final VoidCallback onPreview;
  final Widget Function(VoidCallback) builder;

  @override
  State<TopicTapRegion> createState() => _TopicTapRegionState();
}

class _TopicTapRegionState extends State<TopicTapRegion> {
  final Set<int> _pointers = {};
  bool _preview = false;
  int _sequence = 0;

  void _down(PointerDownEvent event) {
    _sequence++;
    _pointers.add(event.pointer);
    _preview = false;
    if (_pointers.length != 1 || event.buttons != kPrimaryButton) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final point = box.globalToLocal(event.position);
    _preview =
        point.dx >= box.size.width * .75 &&
        point.dx < box.size.width &&
        point.dy >= 0 &&
        point.dy < box.size.height - widget.bottomGap;
  }

  void _up(PointerUpEvent event) {
    if (!_pointers.remove(event.pointer)) return;
    final sequence = _sequence;
    scheduleMicrotask(() {
      if (_sequence == sequence) _preview = false;
    });
  }

  void _cancel(PointerCancelEvent event) {
    _pointers.remove(event.pointer);
    _preview = false;
  }

  void _tap() {
    final preview = _preview;
    _preview = false;
    (preview ? widget.onPreview : widget.onOpen)();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerUp: _up,
    onPointerCancel: _cancel,
    child: widget.builder(_tap),
  );
}
