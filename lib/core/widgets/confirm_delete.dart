import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_theme.dart';

/// Asks before something is deleted that cannot be brought back.
Future<bool> confirmDelete(BuildContext context, {required String title, required String body}) async {
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext c) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(body),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
        FilledButton(style: AppTheme.destructiveButton(c), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ],
    ),
  );
  return ok ?? false;
}

/// The question for a take, wherever it is deleted from.
Future<bool> confirmDeleteTake(BuildContext context) =>
    confirmDelete(context, title: 'Delete this take?', body: 'Its scores, transcript and any kept recording are removed.');
