import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/core/services/recording_service.dart';
import 'package:speakup/core/widgets/app_sheet.dart';
import 'package:speakup/features/practice/domain/entities/practice_session.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// Bottom sheet that plays back a recorded practice session.
class RecordingPlayerSheet extends StatefulWidget {
  const RecordingPlayerSheet({required this.session, super.key});

  final PracticeSession session;

  static Future<void> show(BuildContext context, PracticeSession session) {
    return showAppSheet<void>(context, (_) => RecordingPlayerSheet(session: session));
  }

  @override
  State<RecordingPlayerSheet> createState() => _RecordingPlayerSheetState();
}

class _RecordingPlayerSheetState extends State<RecordingPlayerSheet> {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<void>> _subscriptions = <StreamSubscription<void>>[];
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;
  bool _playing = false;
  bool _loading = true;
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final String? stored = widget.session.recordingPath;
      final String? path = stored == null ? null : await RecordingService.resolve(stored);
      if (!mounted) return;
      if (path == null) {
        _fail();
        return;
      }
      final Duration? length = await _player.setFilePath(path);
      if (!mounted) return;
      _subscriptions
        ..add(_player.positionStream.listen((Duration p) => setState(() => _position = p)))
        ..add(_player.playerStateStream.listen(_onPlayerState, onError: (_) => _fail()));
      setState(() {
        _total = length ?? Duration(seconds: widget.session.durationSeconds);
        _loading = false;
      });
      await _player.play();
    } catch (_) {
      _fail();
    }
  }

  void _onPlayerState(PlayerState s) {
    final bool ended = s.processingState == ProcessingState.completed;
    if (ended && s.playing) unawaited(_player.pause());
    setState(() => _playing = s.playing && !ended);
  }

  void _fail() {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _unavailable = true;
    });
  }

  @override
  void dispose() {
    for (final StreamSubscription<void> s in _subscriptions) {
      unawaited(s.cancel());
    }
    // Closing while it loads can end in an error from the player, with nobody left to tell.
    unawaited(_player.dispose().then((_) {}, onError: (_) {}));
    super.dispose();
  }

  Future<void> _seek(Duration to) async {
    final int ms = to.inMilliseconds.clamp(0, _total.inMilliseconds);
    try {
      await _player.seek(Duration(milliseconds: ms));
    } catch (_) {
      _fail();
    }
  }

  Future<void> _togglePlay() async {
    try {
      if (_playing) {
        await _player.pause();
        return;
      }
      if (_player.processingState == ProcessingState.completed || _position >= _total) await _seek(Duration.zero);
      await _player.play();
    } catch (_) {
      _fail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double max = _total.inMilliseconds.toDouble();

    return AppSheet(
      title: 'Your recording',
      children: <Widget>[
        Text(widget.session.cardTitle, style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xl),
        if (_loading)
          const LinearProgressIndicator()
        else if (_unavailable)
          Text('This recording can no longer be played. Its file has been moved or deleted.', style: theme.textTheme.bodyMedium)
        else ...<Widget>[
          Slider(
            max: max <= 0 ? 1 : max,
            value: max <= 0 ? 0 : _position.inMilliseconds.toDouble().clamp(0, max),
            onChanged: (double v) => _seek(Duration(milliseconds: v.round())),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(formatPracticeMmSs(_position.inSeconds), style: theme.textTheme.labelMedium?.copyWith(fontFeatures: AppTextStyles.figures)),
                Text(formatPracticeMmSs(_total.inSeconds), style: theme.textTheme.labelMedium?.copyWith(fontFeatures: AppTextStyles.figures)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                tooltip: 'Back 10 seconds',
                icon: const Icon(Icons.replay_10),
                onPressed: () => _seek(_position - const Duration(seconds: 10)),
              ),
              const SizedBox(width: AppSpacing.xl),
              IconButton.filled(
                tooltip: _playing ? 'Pause' : 'Play',
                iconSize: 32,
                style: IconButton.styleFrom(
                  fixedSize: const Size.square(64),
                  // The theme's plain icon colour would win over the filled button's own.
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                onPressed: _togglePlay,
              ),
              const SizedBox(width: AppSpacing.xl),
              IconButton(
                tooltip: 'Forward 10 seconds',
                icon: const Icon(Icons.forward_10),
                onPressed: () => _seek(_position + const Duration(seconds: 10)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
