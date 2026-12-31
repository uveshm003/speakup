import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';

/// The text being edited in a [CardNotesEditor]. Whoever creates one disposes it.
class CardNotesController {
  CardNotesController({List<String> guide = const <String>[], List<VocabWord> words = const <VocabWord>[]})
    : _guide = <TextEditingController>[
        for (final String g in guide.isEmpty ? const <String>[''] : guide) TextEditingController(text: g),
      ],
      _words = <_WordFields>[for (final VocabWord w in words) _WordFields(w.word, w.meaning)];

  static const int maxPoints = 5;
  static const int maxWords = 6;

  final List<TextEditingController> _guide;
  final List<_WordFields> _words;

  /// Points with text in them, in order.
  List<String> get guide => _guide.map((TextEditingController c) => c.text.trim()).where((String s) => s.isNotEmpty).toList();

  /// Rows that have a word. The form does not validate while a row has a meaning alone.
  List<VocabWord> get words => <VocabWord>[
    for (final _WordFields w in _words)
      if (w.word.text.trim().isNotEmpty) VocabWord(word: w.word.text.trim(), meaning: w.meaning.text.trim()),
  ];

  void dispose() {
    for (final TextEditingController c in _guide) {
      c.dispose();
    }
    for (final _WordFields w in _words) {
      w.dispose();
    }
  }
}

class _WordFields {
  _WordFields(String word, String meaning) : word = TextEditingController(text: word), meaning = TextEditingController(text: meaning);

  final TextEditingController word;
  final TextEditingController meaning;

  void dispose() {
    word.dispose();
    meaning.dispose();
  }
}

/// Fields for a card's talking points and useful words. Goes inside a [Form].
class CardNotesEditor extends StatefulWidget {
  const CardNotesEditor({required this.controller, super.key});

  final CardNotesController controller;

  @override
  State<CardNotesEditor> createState() => _CardNotesEditorState();
}

class _CardNotesEditorState extends State<CardNotesEditor> {
  List<TextEditingController> get _guide => widget.controller._guide;
  List<_WordFields> get _words => widget.controller._words;

  /// Fields being taken out are still on screen this frame, so their controllers go after it.
  void _disposeLater(VoidCallback dispose) => WidgetsBinding.instance.addPostFrameCallback((_) => dispose());

  // A second tap can land before the row has gone. Going by the row and not by its place, it cannot take out the next one.
  void _removePoint(TextEditingController point) {
    if (_guide.length == 1) {
      _guide.first.clear();
      return;
    }
    setState(() {
      if (_guide.remove(point)) _disposeLater(point.dispose);
    });
  }

  void _removeWord(_WordFields word) => setState(() {
    if (_words.remove(word)) _disposeLater(word.dispose);
  });

  void _addPoint() => setState(() {
    if (_guide.length < CardNotesController.maxPoints) _guide.add(TextEditingController());
  });

  void _addWord() => setState(() {
    if (_words.length < CardNotesController.maxWords) _words.add(_WordFields('', ''));
  });

  void _movePoint(int from, int to) => setState(() => _guide.insert(to, _guide.removeAt(from)));

  Widget _pointRow(TextEditingController point, int i) => Padding(
    key: ObjectKey(point),
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Row(
      children: <Widget>[
        ReorderableDragStartListener(
          index: i,
          child: const Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: Icon(Icons.drag_handle, semanticLabel: 'Drag to reorder'),
          ),
        ),
        Expanded(
          child: TextFormField(
            controller: point,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: 'Point ${i + 1}'),
          ),
        ),
        IconButton(tooltip: 'Remove point ${i + 1}', icon: const Icon(Icons.close), onPressed: () => _removePoint(point)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SectionTitle(title: 'Talking points', subtitle: 'Up to ${CardNotesController.maxPoints}, in the order you want to cover them'),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: _guide.length,
          onReorderItem: _movePoint,
          itemBuilder: (BuildContext context, int i) => _pointRow(_guide[i], i),
        ),
        if (_guide.length < CardNotesController.maxPoints) _AddButton(label: 'Add a point', onPressed: _addPoint),
        const SizedBox(height: AppSpacing.xl),
        const SectionTitle(title: 'Useful words', subtitle: 'Up to ${CardNotesController.maxWords}, with their meanings'),
        for (final (int i, _WordFields word) in _words.indexed)
          Padding(
            key: ObjectKey(word),
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    children: <Widget>[
                      TextFormField(
                        controller: word.word,
                        decoration: const InputDecoration(hintText: 'Word'),
                        validator: (String? v) =>
                            (v ?? '').trim().isEmpty && word.meaning.text.trim().isNotEmpty ? 'Add the word for this meaning' : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: word.meaning,
                        minLines: 1,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(hintText: 'Meaning'),
                      ),
                    ],
                  ),
                ),
                IconButton(tooltip: 'Remove word ${i + 1}', icon: const Icon(Icons.close), onPressed: () => _removeWord(word)),
              ],
            ),
          ),
        if (_words.length < CardNotesController.maxWords) _AddButton(label: 'Add a word', onPressed: _addWord),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Flush.left(
        child: TextButton(onPressed: onPressed, child: Text(label)),
      ),
    );
  }
}
