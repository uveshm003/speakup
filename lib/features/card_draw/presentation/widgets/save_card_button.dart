import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';

/// Keeps a card in the library's Saved list, or takes it out.
class SaveCardButton extends StatefulWidget {
  const SaveCardButton({required this.card, required this.onChanged, super.key});

  final TopicCard card;

  /// Called with the card as it is now stored.
  final ValueChanged<TopicCard> onChanged;

  @override
  State<SaveCardButton> createState() => _SaveCardButtonState();
}

class _SaveCardButtonState extends State<SaveCardButton> {
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    _busy = true;
    final result = await context.read<CardRepository>().toggleFavorite(widget.card.cardId);
    _busy = false;
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(failure.message ?? 'The card could not be saved'))),
      widget.onChanged,
    );
  }

  @override
  Widget build(BuildContext context) => SaveWord(saved: widget.card.isFavorite, onPressed: _toggle);
}

/// "Save", or "Saved" once it is.
class SaveWord extends StatelessWidget {
  const SaveWord({required this.saved, required this.onPressed, super.key});

  final bool saved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: saved ? 'Take out of Saved' : 'Keep in Saved',
      child: TextButton(
        style: saved ? TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary) : null,
        onPressed: onPressed,
        child: Text(saved ? 'Saved' : 'Save'),
      ),
    );
  }
}
