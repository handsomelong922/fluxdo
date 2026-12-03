import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxdo/modules/personal_topic_ui/topic_detail_actions.dart';

void main() {
  testWidgets(
    'three independent controls respect safe area and title spacing',
    (tester) async {
      final presses = <String>[];
      Widget button(String label, IconData icon) => IconButton(
        tooltip: label,
        icon: Icon(icon),
        onPressed: () => presses.add(label),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              padding: EdgeInsets.fromLTRB(12, 32, 12, 0),
            ),
            child: Scaffold(
              appBar: TopicDetailActions(
                back: button('back', Icons.arrow_back),
                search: button('search', Icons.search),
                more: button('more', Icons.more_vert),
              ),
              body: const Text('post title'),
            ),
          ),
        ),
      );
      for (final label in ['back', 'search', 'more']) {
        await tester.tap(find.byTooltip(label));
        expect(
          tester.getRect(find.byTooltip(label)).top,
          greaterThanOrEqualTo(32),
        );
      }
      expect(presses, ['back', 'search', 'more']);
      expect(tester.getTopLeft(find.text('post title')).dy, 80);
      expect(find.byType(AppBar), findsNothing);
    },
  );
}
