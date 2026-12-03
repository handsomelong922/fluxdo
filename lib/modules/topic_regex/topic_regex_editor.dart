import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n/s.dart';
import 'topic_regex_engine.dart';

/// Keeps the source verbatim: no trim, splitting or backslash conversion.
class TopicRegexDraft extends ChangeNotifier {
  TopicRegexDraft(this.original)
    : pattern = TextEditingController(text: original) {
    pattern.addListener(_edited);
    title.addListener(_edited);
  }

  final String original;
  final TextEditingController pattern;
  final title = TextEditingController();
  final _worker = TopicRegexEngine();
  String? match;
  bool tested = false;
  bool busy = false;
  Object? error;
  bool _closed = false;
  int _edit = 0;

  void _edited() {
    _edit++;
    match = null;
    tested = false;
    error = null;
    notifyListeners();
  }

  Future<bool> check({required bool preview}) async {
    if (busy) return false;
    final edit = _edit;
    final raw = pattern.text;
    final sample = title.text;
    if (raw.isEmpty) {
      match = null;
      tested = preview;
      notifyListeners();
      return true;
    }
    busy = true;
    notifyListeners();
    try {
      final answer = await _worker.match(raw, preview ? [sample] : const []);
      if (_closed || edit != _edit) return false;
      error = null;
      match = preview ? answer.single : null;
      tested = preview;
      return true;
    } catch (e) {
      if (!_closed && edit == _edit) {
        error = e;
        tested = false;
        match = null;
      }
      return false;
    } finally {
      if (!_closed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    _worker.dispose();
    pattern.dispose();
    title.dispose();
    super.dispose();
  }
}

class TopicRegexEditor extends StatelessWidget {
  const TopicRegexEditor({super.key, required this.draft});
  final TopicRegexDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) {
        final error = draft.error;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: draft.pattern,
              minLines: 4,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              autocorrect: false,
              enableSuggestions: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              decoration: InputDecoration(
                labelText: l10n.preferences_topicRegexMode,
                helperText: l10n.preferences_topicRegexHelp,
                helperMaxLines: 3,
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: draft.pattern.clear,
                  child: Text(l10n.common_clear),
                ),
                TextButton(
                  onPressed: () => Clipboard.setData(
                    ClipboardData(text: draft.pattern.text),
                  ),
                  child: Text(l10n.preferences_topicRegexCopy),
                ),
                TextButton(
                  onPressed: () => draft.pattern.text = draft.original,
                  child: Text(l10n.preferences_topicRegexRestore),
                ),
              ],
            ),
            TextField(
              controller: draft.title,
              decoration: InputDecoration(
                labelText: l10n.preferences_topicRegexSample,
              ),
              onSubmitted: (_) => draft.check(preview: true),
            ),
            TextButton(
              onPressed: draft.busy || draft.title.text.isEmpty
                  ? null
                  : () => draft.check(preview: true),
              child: Text(l10n.preferences_topicRegexTest),
            ),
            if (error != null)
              Text(
                error is FormatException
                    ? l10n.preferences_topicRegexSyntax(
                        error.offset == null
                            ? error.message
                            : '${error.message} (${error.offset! + 1})',
                      )
                    : l10n.preferences_topicRegexUnavailable,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            else if (draft.tested)
              Text(
                draft.match == null
                    ? l10n.preferences_topicRegexNoMatch
                    : l10n.preferences_topicRegexMatch(draft.match!),
              ),
          ],
        );
      },
    );
  }
}
