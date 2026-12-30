import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';

/// Lines a text or icon button up with the edge of the column by its word, letting only its press area run past.
class Flush extends StatelessWidget {
  const Flush.left({required this.child, super.key}) : _offset = -AppSpacing.md;
  const Flush.right({required this.child, super.key}) : _offset = AppSpacing.md;

  final Widget child;
  final double _offset;

  @override
  Widget build(BuildContext context) => Transform.translate(offset: Offset(_offset, 0), child: child);
}
