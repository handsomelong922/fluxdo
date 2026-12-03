import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/s.dart';
import '../../models/topic.dart';
import '../../services/local_notification_service.dart';
import '../../services/toast_service.dart';
import 'topic_regex_engine.dart';

final topicRegexResultsProvider = Provider((ref) {
  final results = TopicRegexResults(
    onFailure: () {
      final context = navigatorKey.currentContext;
      if (context != null) {
        ToastService.showError(context.l10n.preferences_topicRegexUnavailable);
      }
    },
  );
  ref.onDispose(results.dispose);
  return results;
});

typedef TopicRegexBatch = ({String pattern, List<Topic> topics});

final topicRegexBatchProvider = FutureProvider.autoDispose
    .family<Set<String>?, TopicRegexBatch>((ref, batch) {
      return ref
          .watch(topicRegexResultsProvider)
          .scan(batch.pattern, batch.topics);
    });

/// Keep results by exact title so refresh and pagination only scan new text.
class TopicRegexResults {
  TopicRegexResults({this.onFailure});

  final void Function()? onFailure;
  final TopicRegexEngine _worker = TopicRegexEngine();
  final _titles = LinkedHashMap<String, bool>();
  String? _pattern;
  bool _failed = false;
  int _revision = 0;
  Future<void> _tail = Future.value();

  bool previouslyMatched(String pattern, String title) =>
      pattern == _pattern && !_failed && _titles[title] == true;

  Future<Set<String>?> scan(String pattern, List<Topic> topics) {
    if (_pattern != pattern) {
      _pattern = pattern;
      _titles.clear();
      _failed = false;
      _revision++;
    }
    final rev = _revision;
    final keys = topics.map((t) => t.title).toSet();
    final task = _tail.then((_) async {
      if (_failed || rev != _revision) return null;
      final unseen = keys
          .where((title) => !_titles.containsKey(title))
          .toList();
      try {
        if (unseen.isNotEmpty) {
          final result = await _worker.match(pattern, unseen);
          if (rev != _revision) return null;
          for (var i = 0; i < unseen.length; i++) {
            _titles[unseen[i]] = result[i] != null;
          }
        }
        final matches = {
          for (final title in keys)
            if (_titles[title]!) title,
        };
        while (_titles.length > 8192) {
          _titles.remove(_titles.keys.first);
        }
        return matches;
      } catch (_) {
        if (rev == _revision) {
          _failed = true;
          _titles.clear();
          onFailure?.call();
        }
        return null;
      }
    });
    _tail = task.then<void>((_) {});
    return task;
  }

  void dispose() {
    _revision++;
    _worker.dispose();
  }
}

/// Watches exactly this snapshot. Existing titles retain their results during
/// pagination; new titles are evaluated off-isolate before the next repaint.
bool Function(String)? watchTopicRegex(
  WidgetRef ref,
  String pattern,
  List<Topic> topics,
) {
  if (pattern.isEmpty || topics.isEmpty) return null;
  final batch = ref.watch(
    topicRegexBatchProvider((pattern: pattern, topics: topics)),
  );
  if (batch.hasValue && !batch.isLoading) return batch.value?.contains;
  final results = ref.read(topicRegexResultsProvider);
  return (title) => results.previouslyMatched(pattern, title);
}

Future<bool Function(String)?> resolveTopicRegex(
  WidgetRef ref,
  String pattern,
  List<Topic> topics,
) async {
  if (pattern.isEmpty || topics.isEmpty) return null;
  final matches = await ref
      .read(topicRegexResultsProvider)
      .scan(pattern, topics);
  return matches?.contains;
}
