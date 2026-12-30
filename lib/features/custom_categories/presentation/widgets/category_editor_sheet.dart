import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_state.dart';

/// Marks to choose from for a group of cards.
const List<String> kCategoryPresetEmojis = <String>[
  '📚',
  '💡',
  '🎯',
  '🌟',
  '💼',
  '🔬',
  '🎨',
  '🏋️',
  '🧠',
  '📝',
  '🌍',
  '💬',
  '🎤',
  '🚀',
  '🎓',
  '✨',
  '💪',
  '📌',
  '🎭',
  '🔥',
  '🏆',
  '🎵',
  '🌱',
  '⚡',
];

Future<void> showCategoryEditorSheet({required BuildContext context, CustomCategory? editing}) {
  final CustomCategoryBloc bloc = context.read<CustomCategoryBloc>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider<CustomCategoryBloc>.value(
      value: bloc,
      child: _CategoryEditor(editing: editing),
    ),
  );
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({this.editing});

  final CustomCategory? editing;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  static const int _maxName = 30;

  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.editing?.name);
  late String _emoji = widget.editing?.iconEmoji ?? kCategoryPresetEmojis.first;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    final String t = (v ?? '').trim();
    if (t.isEmpty) return 'Give it a name';
    if (t.length < 2) return 'Use at least 2 characters';
    return null;
  }

  void _save() {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final String name = _name.text.trim();
    final CustomCategory? editing = widget.editing;
    context.read<CustomCategoryBloc>().add(
      editing == null
          ? CategoryCreateRequested(name: name, emoji: _emoji)
          : CategoryUpdateRequested(CustomCategory(categoryId: editing.categoryId, name: name, iconEmoji: _emoji, createdAt: editing.createdAt)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);

    return BlocConsumer<CustomCategoryBloc, CustomCategoryState>(
      listenWhen: (CustomCategoryState p, CustomCategoryState c) => c.opSeq != p.opSeq || c.errorMessage != p.errorMessage,
      listener: (BuildContext context, CustomCategoryState state) {
        if (!_saving) return;
        if (state.errorMessage == null) {
          Navigator.of(context).pop();
        } else {
          setState(() => _saving = false);
        }
      },
      builder: (BuildContext context, CustomCategoryState state) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(widget.editing == null ? 'New group' : 'Edit group', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _name,
                maxLength: _maxName,
                textCapitalization: TextCapitalization.sentences,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                validator: _validateName,
                decoration: const InputDecoration(labelText: 'Name', hintText: 'Interview questions'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Mark', style: theme.textTheme.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  for (final String e in kCategoryPresetEmojis)
                    Semantics(
                      selected: e == _emoji,
                      button: true,
                      child: Material(
                        color: tokens.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          side: BorderSide(color: e == _emoji ? theme.colorScheme.primary : tokens.border, width: e == _emoji ? 2 : 1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => setState(() => _emoji = e),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Center(
                              child: Text(e, textScaler: TextScaler.noScaling, style: theme.textTheme.headlineMedium),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(state.errorMessage!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                ),
              FilledButton(onPressed: _saving ? null : _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
