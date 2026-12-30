import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/card_draw/domain/entities/difficulty.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes_editor.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';

/// Writes a new card, or edits one of the user's own.
class CreateCardScreen extends StatefulWidget {
  const CreateCardScreen({required this.args, super.key});

  final CreateCardRouteArgs args;

  @override
  State<CreateCardScreen> createState() => _CreateCardScreenState();
}

class _CreateCardScreenState extends State<CreateCardScreen> {
  static const int _maxTitle = 150;

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TopicCard? _existing = widget.args.existingCard;
  late final TextEditingController _title = TextEditingController(text: _existing?.title);
  late final CardNotesController _notes = CardNotesController(guide: _existing?.guide ?? const [], words: _existing?.vocabBoost ?? const []);
  late Difficulty _difficulty = _existing?.difficulty ?? Difficulty.beginner;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _validateTitle(String? v) {
    final String t = (v ?? '').trim();
    if (t.isEmpty) return 'Write the topic first';
    if (t.length < 10) return 'Use at least 10 characters';
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);

    final TopicCard card = TopicCard(
      cardId: _existing?.cardId ?? 'card_${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      category: widget.args.category.name,
      difficulty: _difficulty,
      guide: _notes.guide,
      vocabBoost: _notes.words,
      isCustom: true,
      isFavorite: _existing?.isFavorite ?? false,
      createdAt: _existing?.createdAt ?? DateTime.now(),
      customCategoryId: widget.args.category.categoryId,
    );
    final CardRepository repo = context.read<CardRepository>();
    final result = _existing == null ? await repo.addCustomCard(card) : await repo.updateCustomCard(card);
    if (!mounted) return;

    result.fold((failure) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(failure.message ?? 'Could not save the card')));
    }, (_) => context.pop(true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? 'New card' : 'Edit card')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: AppLayout.pagePadding(context),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SectionTitle(title: 'Topic', subtitle: 'Goes in ${widget.args.category.name}'),
                  TextFormField(
                    controller: _title,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: _maxTitle,
                    textCapitalization: TextCapitalization.sentences,
                    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                    validator: _validateTitle,
                    decoration: const InputDecoration(hintText: 'Describe a time you changed your mind'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const SectionTitle(title: 'Level'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final (Difficulty d, String label) in const <(Difficulty, String)>[
                        (Difficulty.beginner, 'Beginner'),
                        (Difficulty.intermediate, 'Intermediate'),
                        (Difficulty.advanced, 'Advanced'),
                      ])
                        ChoiceChip(label: Text(label), selected: _difficulty == d, onSelected: (_) => setState(() => _difficulty = d)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  CardNotesEditor(controller: _notes),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Save card')),
      ),
    );
  }
}
