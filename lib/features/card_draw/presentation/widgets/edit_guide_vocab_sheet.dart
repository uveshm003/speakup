import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes_editor.dart';

/// Edits the talking points and words of any card. Pops the updated [TopicCard], or null when dismissed.
class EditGuideVocabSheet extends StatefulWidget {
  const EditGuideVocabSheet({required this.card, required this.repo, super.key});

  final TopicCard card;
  final CardRepository repo;

  @override
  State<EditGuideVocabSheet> createState() => _EditGuideVocabSheetState();
}

class _EditGuideVocabSheetState extends State<EditGuideVocabSheet> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final CardNotesController _notes = CardNotesController(guide: widget.card.guide, words: widget.card.vocabBoost);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.repo.updateCardContent(cardId: widget.card.cardId, guide: _notes.guide, vocab: _notes.words);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _saving = false;
        _error = failure.message ?? 'Could not save';
      }),
      (TopicCard updated) => Navigator.of(context).pop(updated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      // Keeps the fields and the button above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(widget.card.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xl),
              CardNotesEditor(controller: _notes),
              const SizedBox(height: AppSpacing.xl),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                ),
              FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
