import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while [on]. Nobody touches the phone while they speak, so it would otherwise go dark after half a
/// minute and take the microphone with it.
class KeepAwake extends StatefulWidget {
  const KeepAwake({required this.child, super.key, this.on = true});

  final bool on;
  final Widget child;

  /// Turns the screen's sleep off and on. Replaced in tests.
  @visibleForTesting
  static Future<void> Function(bool awake) set = (bool awake) => WakelockPlus.toggle(enable: awake);

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  /// How many are on. One page can open over another, and the first to close must not let the screen go dark for the second.
  static int _holders = 0;

  void _hold(bool on) {
    _holders += on ? 1 : -1;
    // A phone that cannot do it still runs the session.
    if (_holders == (on ? 1 : 0)) unawaited(KeepAwake.set(on).then((_) {}, onError: (_) {}));
  }

  @override
  void initState() {
    super.initState();
    if (widget.on) _hold(true);
  }

  @override
  void didUpdateWidget(KeepAwake old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _hold(widget.on);
  }

  @override
  void dispose() {
    if (widget.on) _hold(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
