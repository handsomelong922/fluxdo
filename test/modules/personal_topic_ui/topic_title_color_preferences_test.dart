import 'package:flutter_test/flutter_test.dart';
import 'package:fluxdo/models/topic_card_style.dart';

void main() {
  test('custom title color round-trips and can reset without losing style', () {
    const previous = TopicCardStyle(showAuthor: false, titleFontSize: 17);
    final saved = previous.copyWith(titleColor: 0xFF336699);
    expect(saved, isNot(previous));
    expect(TopicCardStyle.fromJsonString(saved.toJsonString()), saved);
    final reset = saved.copyWith(resetTitleColor: true);
    expect(reset, previous);
    expect(TopicCardStyle.fromJsonString(reset.toJsonString()), previous);
  });

  test('legacy and malformed color fields keep other settings', () {
    for (final json in [
      '{"titleFontSize":17,"showTags":false}',
      '{"titleFontSize":17,"showTags":false,"titleColor":"336699"}',
      '{"titleFontSize":17,"showTags":false,"titleColor":3355443}',
    ]) {
      final style = TopicCardStyle.fromJsonString(json);
      expect(style.titleColor, isNull);
      expect(style.titleFontSize, 17);
      expect(style.showTags, isFalse);
    }
  });
}
