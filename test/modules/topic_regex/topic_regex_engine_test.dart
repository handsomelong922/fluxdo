import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fluxdo/modules/topic_regex/topic_regex_engine.dart';
import 'package:fluxdo/providers/preferences_provider.dart';

void main() {
  late TopicRegexEngine engine;
  setUp(() => engine = TopicRegexEngine());
  tearDown(() => engine.dispose());

  test(
    'mixed titles, boundaries, distance, nested and optional groups',
    () async {
      const pattern =
          r'coding\s*plan(?:\s*lite)?|冰[的の]|(?:求|出).{0,20}?(?:邀请(?:码|链接))|'
          r'(?:5\.[54]).{0,20}?用不了|\b(?:mac|apple)\b|(?:\d{1,3}|[一二三]+)岁';
      final titles = [
        'CODING  PLAN lite 使用心得',
        '冰の标题',
        '求一个邀请链接谢谢',
        '求${List.filled(21, '甲').join()}邀请码',
        '5.5 现在用不了',
        '5x5 现在用不了',
        'machine',
        '[mac]',
        'APPLE',
        '29岁',
        '二三岁',
        'Flutter 状态管理',
        '源码中的 coding\\splan',
      ];
      final hits = await engine.match(pattern, titles);
      expect(hits, [
        'CODING  PLAN lite',
        '冰の',
        '求一个邀请链接',
        null,
        '5.5 现在用不了',
        null,
        null,
        'mac',
        'APPLE',
        '29岁',
        '二三岁',
        null,
        null,
      ]);
      expect(await engine.match(pattern, titles), hits);
    },
  );

  test('long expressions and escaped characters are not rewritten', () async {
    final prefix = List.generate(1300, (i) => 'EXACT_${i}_END').join('|');
    final pattern = '$prefix|${r'foo\s*bar|literal\\s|^[A-Z]{2}$'}';
    expect(pattern.length, greaterThan(10000));
    expect(
      await engine.match(pattern, [
        'exact_1299_end',
        'foo  bar',
        r'literal\s',
        'xy',
        'unmatched',
      ]),
      ['exact_1299_end', 'foo  bar', r'literal\s', 'xy', null],
    );
  });

  test(
    'invalid pattern returns an error and earlier valid pattern still works',
    () async {
      expect(await engine.match(r'a\sb', ['a b']), ['a b']);
      await expectLater(engine.match('[(abc', const []), throwsFormatException);
      expect(await engine.match(r'a\sb', ['a b']), ['a b']);
      expect(await engine.match(r'a\\sb', ['a b', r'a\sb']), [null, r'a\sb']);
    },
  );

  test(
    'backtracking timeout does not block UI isolate or poison later rules',
    () async {
      final bounded = TopicRegexEngine(
        budget: const Duration(milliseconds: 350),
      );
      addTearDown(bounded.dispose);
      final probe = Completer<void>();
      Timer(const Duration(milliseconds: 10), probe.complete);
      final attack = bounded.match(r'^(a+)+$', [
        '${List.filled(300, 'a').join()}!',
      ]);
      final rejected = expectLater(attack, throwsA(isA<TimeoutException>()));
      await probe.future;
      await rejected;
      expect(await bounded.match('abc', ['ABC']), ['ABC']);
    },
  );

  test('stored regex retains whitespace, newlines and slash count; old settings default off', () {
    const logical =
        ' abc\n'
        r'(?:a\s|b\\s)'
        ' ';
    const serialized = r'{"enabled":true,"pattern":" abc\n(?:a\\s|b\\\\s) "}';
    expect(PreferencesNotifier.readTopicRegex(serialized), (
      enabled: true,
      pattern: logical,
    ));
    expect(PreferencesNotifier.readTopicRegex(null), (
      enabled: false,
      pattern: '',
    ));
    expect(PreferencesNotifier.readTopicRegex('invalid'), (
      enabled: false,
      pattern: '',
    ));
  });
}
