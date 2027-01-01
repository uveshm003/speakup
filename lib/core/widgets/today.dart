import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

/// Keeps the day up to date for everything under it. A phone app stays open for days, and a page that only looked at the date
/// when its data changed would still say "Today" about yesterday.
class Today extends StatefulWidget {
  const Today({required this.child, super.key});

  final Widget child;

  /// The day it is on the phone, at midnight. Whoever asks is built again when it changes.
  static DateTime of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Day>()?.day ?? _dayNow();

  static DateTime _dayNow() {
    final DateTime now = clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> {
  DateTime _day = Today._dayNow();
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A sleeping phone stops the timer, so the day is looked at again on the way back.
    _lifecycle = AppLifecycleListener(onShow: _look, onResume: _look);
    _wait();
  }

  void _wait() {
    _midnight?.cancel();
    final DateTime now = clock.now();
    _midnight = Timer(DateTime(now.year, now.month, now.day + 1).difference(now) + const Duration(seconds: 1), _look);
  }

  void _look() {
    final DateTime day = Today._dayNow();
    if (day != _day) setState(() => _day = day);
    _wait();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Day(day: _day, child: widget.child);
}

class _Day extends InheritedWidget {
  const _Day({required this.day, required super.child});

  final DateTime day;

  @override
  bool updateShouldNotify(_Day old) => old.day != day;
}
