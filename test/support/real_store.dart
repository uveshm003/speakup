import 'dart:io';

import 'package:speakup/objectbox.g.dart';

/// Why the tests on the app's real database cannot run here, or null when they can.
final String? noDatabase = File('lib/libobjectbox.${Platform.isMacOS ? 'dylib' : 'so'}').existsSync()
    ? null
    : 'Run tool/get_objectbox.sh once to test the real database.';

/// A new, empty database of its own. Close it when done.
Store openRealStore(Directory folder) => Store(getObjectBoxModel(), directory: '${folder.path}/objectbox');
