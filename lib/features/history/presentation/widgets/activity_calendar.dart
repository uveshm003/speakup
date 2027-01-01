import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/today.dart';

/// A month of days. A day with practice in it has a claret line under it, longer for more sessions.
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

  int _monthsBack = 0;

  static String _key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final DateTime now = widget.now ?? Today.of(context);
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime month = DateTime(today.year, today.month - _monthsBack);

    // Built from day numbers, never by adding 24 hours, so a clock change cannot repeat or skip a day.
    final List<DateTime?> days = <DateTime?>[
      for (int i = 1; i < month.weekday; i++) null,
      for (int d = 1; d <= DateTime(month.year, month.month + 1, 0).day; d++) DateTime(month.year, month.month, d),
    ];
    while (days.length % 7 != 0) {
      days.add(null);
    }
    final int practised = days.where((DateTime? d) => d != null && (widget.counts[_key(d)] ?? 0) > 0).length;

    final TextTheme text = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(DateFormat.yMMMM().format(month), style: text.titleMedium),
                      Text('$practised ${practised == 1 ? 'day' : 'days'} with practice', style: text.bodySmall),
                    ],
                  ),
                ),
                IconButton(tooltip: 'Previous month', icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _monthsBack++)),
                IconButton(
                  tooltip: 'Next month',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _monthsBack == 0 ? null : () => setState(() => _monthsBack--),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  for (final String d in _weekdays)
                    Expanded(
                      child: Text(d, textAlign: TextAlign.center, style: text.labelSmall),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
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
    return SizedBox(
      height: 52,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Flexible(
            child: FittedBox(
              child: Text(
                '${day.day}',
                semanticsLabel: '${DateFormat.MMMMd().format(day)}, $count ${count == 1 ? 'session' : 'sessions'}${day == today ? ', today' : ''}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontFeatures: AppTextStyles.figures,
                  fontWeight: day == today ? FontWeight.w800 : FontWeight.w500,
                  color: day == today || count > 0 ? null : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: 10.0 * count.clamp(1, 3),
            height: 4,
            child: count == 0 ? null : ColoredBox(color: SpeakUpThemeTokens.of(context).voice),
          ),
        ],
      ),
    );
  }
}
