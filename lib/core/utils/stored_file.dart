import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Finds the file behind [storedPath] in the app's own [folder], or null when it is gone.
///
/// Only the name of the stored path counts. An iPhone moves the app's folder when it updates the app, so the rest may be out of
/// date, and a path that came from a backup file may point anywhere, which must never be played or deleted.
Future<File?> storedFile(String folder, String storedPath) async {
  final String name = storedPath.split(RegExp(r'[/\\]')).last;
  final File file = File('${(await getApplicationDocumentsDirectory()).path}/$folder/$name');
  return await file.exists() ? file : null;
}
