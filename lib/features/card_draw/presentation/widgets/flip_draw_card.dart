import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:speakup/config/theme/app_durations.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';

/// A blank ruled card that turns over to show the topic. Tap it to skip the wait.
///
/// [onFlipPhaseChanged] syncs flip animation state to BLoC.
class FlipDrawCard extends StatefulWidget {
  const FlipDrawCard({
    required this.card,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onRedraw,
    required this.onOpenDetail,
    super.key,
    this.onFlipPhaseChanged,
  });

  final TopicCard card;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  /// Also triggered by swiping the card aside.
  final VoidCallback onRedraw;
  final VoidCallback onOpenDetail;
  final ValueChanged<bool>? onFlipPhaseChanged;

  @override
  State<FlipDrawCard> createState() => _FlipDrawCardState();
}

class _FlipDrawCardState extends State<FlipDrawCard> with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(vsync: this, duration: AppDurations.slow)..addStatusListener(_onStatus);
  late final Animation<double> _turn = CurvedAnimation(parent: _flip, curve: Curves.easeInOutCubic);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _deal();
    }
  }

  @override
  void didUpdateWidget(covariant FlipDrawCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.cardId != widget.card.cardId) _deal();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      HapticFeedback.lightImpact();
      widget.onFlipPhaseChanged?.call(false);
    }
  }

  void _deal() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _flip.value = 1;
      return;
    }
    _flip.value = 0;
    Future<void>.delayed(AppDurations.normal, () {
      if (mounted && _flip.isDismissed) {
        widget.onFlipPhaseChanged?.call(true);
        _flip.forward();
      }
    });
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip.isDismissed ? () => _flip.forward() : null,
      onHorizontalDragEnd: (DragEndDetails d) {
        if (d.velocity.pixelsPerSecond.dx.abs() > 280) widget.onRedraw();
      },
      child: AnimatedBuilder(
        animation: _turn,
        builder: (BuildContext context, Widget? face) {
          final double angle = _turn.value * pi;
          final bool showTopic = angle >= pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(showTopic ? angle - pi : angle),
            // The topic face always takes part in layout, so both sides are the size of the text.
            child: Stack(
              children: <Widget>[
                Visibility(visible: showTopic, maintainState: true, maintainAnimation: true, maintainSize: true, child: face!),
                if (!showTopic) const Positioned.fill(child: _BlankCard()),
              ],
            ),
          );
        },
        child: _TopicFace(
          card: widget.card,
          isFavorite: widget.isFavorite,
          onToggleFavorite: widget.onToggleFavorite,
          onOpenDetail: widget.onOpenDetail,
        ),
      ),
    );
  }
}

class _BlankCard extends StatelessWidget {
  const _BlankCard();

  @override
  Widget build(BuildContext context) {
    final TextStyle style = Theme.of(context).textTheme.headlineLarge!.copyWith(height: 1.4);
    return CueCard(
      expandBody: true,
      ruleStyle: style,
      heading: SizedBox(
        height: 48,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text('SpeakUp', style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      child: const SizedBox.shrink(),
    );
  }
}

class _TopicFace extends StatelessWidget {
  const _TopicFace({required this.card, required this.isFavorite, required this.onToggleFavorite, required this.onOpenDetail});

  final TopicCard card;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle style = (card.title.length > 80 ? theme.textTheme.headlineMedium! : theme.textTheme.headlineLarge!).copyWith(height: 1.4);
    final String help = <String>[
      if (card.guide.isNotEmpty) '${card.guide.length} ${card.guide.length == 1 ? 'talking point' : 'talking points'}',
      if (card.vocabBoost.isNotEmpty) '${card.vocabBoost.length} ${card.vocabBoost.length == 1 ? 'useful word' : 'useful words'}',
    ].join(', ');

    return CueCard(
      ruleStyle: style,
      heading: Row(
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                CategoryLabel(category: card.category),
                DifficultyBadge(difficulty: SpeakUpDifficulty.values.byName(card.difficulty.name)),
              ],
            ),
          ),
          FavoriteButton(isFavorite: isFavorite, onPressed: onToggleFavorite),
        ],
      ),
      footer: ListTile(onTap: onOpenDetail, title: Text(help.isEmpty ? 'Add talking points' : help), trailing: const Icon(Icons.chevron_right)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! * 5),
        child: Text(card.title, style: style),
      ),
    );
  }
}

/// Heart toggle used on the drawn card and on the card's own page.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({required this.isFavorite, required this.onPressed, super.key});

  final bool isFavorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
      onPressed: onPressed,
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite ? SpeakUpThemeTokens.of(context).live : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
