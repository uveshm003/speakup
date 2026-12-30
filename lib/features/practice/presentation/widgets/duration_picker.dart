import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/features/practice/presentation/utils/practice_format.dart';

/// Common lengths as chips, plus a field for any other length up to an hour.
class DurationPicker extends StatefulWidget {
  const DurationPicker({required this.initialSeconds, required this.onChanged, super.key});

  final int initialSeconds;

  /// Called with null while the typed length is not usable.
  final ValueChanged<int?> onChanged;

  @override
  State<DurationPicker> createState() => _DurationPickerState();
}

class _DurationPickerState extends State<DurationPicker> {
  static const List<int> _presets = <int>[30, 60, 120, 180, 300];
  static const int _maxSeconds = 3600;

  final TextEditingController _field = TextEditingController();
  late int _seconds = widget.initialSeconds;
  late bool _custom = !_presets.contains(widget.initialSeconds);
  bool _minutes = false;

  @override
  void initState() {
    super.initState();
    if (_custom) _fillField();
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// Puts the current length in the field, in minutes when it is a whole number of them.
  void _fillField() {
    _minutes = _seconds >= 60 && _seconds % 60 == 0;
    _field.text = '${_minutes ? _seconds ~/ 60 : _seconds}';
  }

  int? get _typed {
    final int? n = int.tryParse(_field.text);
    if (n == null || n <= 0) return null;
    final int seconds = _minutes ? n * 60 : n;
    return seconds > _maxSeconds ? null : seconds;
  }

  void _readField() {
    final int? typed = _typed;
    setState(() => _seconds = typed ?? _seconds);
    widget.onChanged(typed);
  }

  void _pick(int seconds) {
    FocusScope.of(context).unfocus();
    setState(() {
      _custom = false;
      _seconds = seconds;
    });
    widget.onChanged(seconds);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final int s in _presets)
              ChoiceChip(label: Text(formatPracticeDurationLabel(s)), selected: !_custom && _seconds == s, onSelected: (_) => _pick(s)),
            ChoiceChip(
              label: const Text('Other'),
              selected: _custom,
              onSelected: (_) {
                if (_custom) return;
                setState(() {
                  _custom = true;
                  _fillField();
                });
              },
            ),
          ],
        ),
        if (_custom) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _field,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            decoration: InputDecoration(
              labelText: _minutes ? 'Minutes' : 'Seconds',
              errorText: _typed == null ? 'Enter a time up to 60 minutes' : null,
            ),
            onChanged: (_) => _readField(),
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<bool>>[
              ButtonSegment<bool>(value: false, label: Text('Seconds')),
              ButtonSegment<bool>(value: true, label: Text('Minutes')),
            ],
            selected: <bool>{_minutes},
            onSelectionChanged: (Set<bool> next) {
              _minutes = next.first;
              _readField();
            },
          ),
        ],
      ],
    );
  }
}
