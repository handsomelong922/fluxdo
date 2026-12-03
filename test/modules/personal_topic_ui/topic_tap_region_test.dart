import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxdo/modules/personal_topic_ui/topic_tap_region.dart';

void main() {
  testWidgets('right quarter previews; other taps open; drag does neither', (
    tester,
  ) async {
    var opens = 0;
    var previews = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: TopicTapRegion(
              bottomGap: 8,
              onOpen: () => opens++,
              onPreview: () => previews++,
              builder: (onTap) => GestureDetector(
                key: const ValueKey('card'),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                onLongPress: () => previews++,
                child: const SizedBox(width: 200, height: 80),
              ),
            ),
          ),
        ),
      ),
    );
    final card = find.byKey(const ValueKey('card'));
    final origin = tester.getTopLeft(card);
    await tester.tapAt(origin + const Offset(149, 24));
    await tester.tapAt(origin + const Offset(150, 24));
    await tester.longPressAt(origin + const Offset(25, 24));
    final drag = await tester.startGesture(origin + const Offset(180, 48));
    await drag.moveBy(const Offset(0, 35));
    await drag.up();
    expect(opens, 1);
    expect(previews, 2);
  });
}
