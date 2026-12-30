import 'package:flutter/material.dart';

/// Offers to take back a deletion for as long as the blocs wait before carrying it out.
void showUndoSnackBar(BuildContext context, {required String message, required VoidCallback onUndo}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
        duration: const Duration(seconds: 5),
        // A bar with an action stays up by default; this one has to go when the undo does.
        persist: false,
        action: SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
}
