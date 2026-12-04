import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as app;
import 'package:fluxdo/modules/personal_topic_ui/topic_detail_actions.dart';
import 'package:fluxdo/modules/personal_topic_ui/topic_home_card_scope.dart';
import 'package:fluxdo/models/topic.dart';
import 'package:fluxdo/models/topic_card_style.dart';
import 'package:fluxdo/widgets/topic/topic_card_layout.dart';

void main() {
  test('关闭首页头像的偏好可保存，旧设置默认仍显示', () {
    final old = TopicCardStyle.fromJsonString('{"animatedAvatar":false}');
    expect(old.hideHomeAvatar, isFalse);
    expect(old.animatedAvatar, isFalse);
    final saved = TopicCardStyle.fromJsonString(
      old.copyWith(hideHomeAvatar: true).toJsonString(),
    );
    expect(saved.hideHomeAvatar, isTrue);
    expect(saved.animatedAvatar, isFalse);
    expect(saved.copyWith(hideHomeAvatar: false), old);
  });

  testWidgets('空白操作区可拖动，帖子可滚到同一高度，三个按钮仍可用', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final presses = <String>[];
    Widget button(String name) => IconButton(
      tooltip: name,
      icon: const Icon(Icons.circle),
      onPressed: () => presses.add(name),
    );
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(top: 32)),
        child: Scaffold(body: TopicReadingChrome(
          actions: TopicDetailActions(
            back: button('back'),
            search: button('search'),
            more: button('more'),
          ),
          child: Builder(builder: (context) => ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              TopicReadingChrome.leadingSpace(context),
              const SizedBox(height: 30, child: Text('post title')),
              const SizedBox(height: 1200),
            ],
          )),
        )),
      ),
    ));
    expect(tester.getTopLeft(find.text('post title')).dy, 80);
    final backTop = tester.getTopLeft(find.byTooltip('back')).dy;
    expect(backTop, greaterThanOrEqualTo(32));
    final center = tester.getCenter(find.byTooltip('back'));
    final gesture = await tester.startGesture(Offset(350, center.dy));
    await gesture.moveBy(const Offset(0, -28));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -16));
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
    expect(tester.getTopLeft(find.text('post title')).dy, lessThan(80));
    await gesture.up();
    await tester.pumpAndSettle();
    for (final name in ['back', 'search', 'more']) {
      await tester.tap(find.byTooltip(name));
    }
    expect(presses, ['back', 'search', 'more']);
  });

  testWidgets('仅主页启用无头像布局，标签移到左边且使用独立缓存', (
    tester,
  ) async {
    final topic = Topic.fromJson({
      'id': 98,
      'title': 'Widget fixture',
      'fancy_title': 'Widget fixture',
      'category_id': 7,
      'tags': ['test-tag'],
    });
    late TopicCardLayout normal;
    late TopicCardLayout home;
    Widget measure(bool isHome) => Builder(builder: (context) {
      final hidden = TopicHomeCardScope.hidesAvatar(context);
      final layout = TopicCardLayout.obtain(
        identity: 'fx2-avatar-probe',
        topic: topic,
        width: 360,
        theme: app.ThemeData(),
        category: null,
        emojiUrlOf: (_) => '',
        hideAvatar: hidden,
      );
      if (isHome) {
        home = layout;
      } else {
        normal = layout;
      }
      return const SizedBox.shrink();
    });
    await tester.pumpWidget(MaterialApp(home: Column(children: [
      measure(false),
      TopicHomeCardScope(child: measure(true)),
    ])));
    expect(normal.avatarRect.isEmpty, isFalse);
    expect(home.avatarRect.isEmpty, isTrue);
    expect(home.avatarUrl, isNull);
    expect(home.animatedAvatarUrl, isNull);
    expect(home.catTags, isNotNull);
    expect(home.catTagsOffset.dx, lessThan(normal.catTagsOffset.dx));
    expect(home.cardHeight, lessThanOrEqualTo(normal.cardHeight));
  });
}
