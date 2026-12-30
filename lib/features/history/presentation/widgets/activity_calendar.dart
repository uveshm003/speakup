import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/app_card.dart';

/// Days practised, a week or a month at a time. Fuller days are darker.
class ActivityCalendar extends StatefulWidget {
  const ActivityCalendar({required this.counts, super.key, this.now});

  /// Sessions per day, keyed `yyyy-MM-dd`.
  final Map<String, int> counts;

  /// Stands in for today in tests.
  final DateTime? now;

  @override
  State<ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends State<ActivityCalendar> {
  static const List<String> _weekdays = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  bool _showMonth = false;
  int _monthsBack = 0;

  static String _key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final DateTime now = widget.now ?? DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime month = DateTime(today.year, today.month - _monthsBack);

    // Built from day numbers, never by adding 24 hours, so a clock change cannot repeat or skip a day.
    final List<DateTime?> days = _showMonth
        ? <DateTime?>[
            for (int i = 1; i < month.weekday; i++) null,
            for (int d = 1; d <= DateTime(month.year, month.month + 1, 0).day; d++) DateTime(month.year, month.month, d),
          ]
        : <DateTime?>[for (int i = 1; i <= 7; i++) DateTime(today.year, today.month, today.day - today.weekday + i)];
    while (days.length % 7 != 0) {
      days.add(null);
    }

    final ThemeData theme = Theme.of(context);
    return AppCard(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(_showMonth ? DateFormat.yMMMM().format(month) : 'This week', style: theme.textTheme.titleMedium)),
                  if (_showMonth) ...<Widget>[
                    IconButton(tooltip: 'Previous month', icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _monthsBack++)),
                    IconButton(
                      tooltip: 'Next month',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _monthsBack == 0 ? null : () => setState(() => _monthsBack--),
                    ),
                  ],
                  TextButton(
                    onPressed: () => setState(() {
                      _showMonth = !_showMonth;
                      _monthsBack = 0;
                    }),
                    child: Text(_showMonth ? 'Week' : 'Month'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ExcludeSemantics(
                child: Row(
                  children: <Widget>[
                    for (final String d in _weekdays)
                      Expanded(
                        child: Text(d, textAlign: TextAlign.center, style: theme.textTheme.labelSmall),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (int row = 0; row < days.length; row += 7)
                Row(
                  children: <Widget>[
                    for (final DateTime? day in days.sublist(row, row + 7))
                      Expanded(
                        child: day == null ? const SizedBox.shrink() : _Day(day: day, today: today, count: widget.counts[_key(day)] ?? 0),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.today, required this.count});

  final DateTime day;
  final DateTime today;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final (Color fill, Color ink) = switch (count) {
      0 => (Colors.transparent, scheme.onSurfaceVariant),
      1 => (scheme.primaryContainer, scheme.onPrimaryContainer),
      2 => (scheme.secondary, scheme.onSecondary),
      _ => (scheme.primary, scheme.onPrimary),
    };
    return Padding(
      padding: const EdgeInsets.all(2),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: day == today ? Border.all(color: SpeakUpThemeTokens.of(context).margin, width: 2) : null,
          ),
          child: FittedBox(
            child: Text(
              '${day.day}',
              semanticsLabel: '${DateFormat.MMMMd().format(day)}, $count ${count == 1 ? 'session' : 'sessions'}',
              style: theme.textTheme.labelMedium?.copyWith(color: ink, fontWeight: count > 0 ? FontWeight.w700 : null),
            ),
          ),
        ),
      ),
    );
  }
}
