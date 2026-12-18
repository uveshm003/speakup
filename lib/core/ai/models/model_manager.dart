import 'package:equatable/equatable.dart';

import 'model_catalog.dart';

enum ModelPhase { unsupported, notInstalled, downloading, installed, failed }

class ModelState extends Equatable {
  const ModelState(this.phase, {this.progress = 0, this.message = ''});

  static const ModelState notInstalled = ModelState(ModelPhase.notInstalled);

  final ModelPhase phase;

  /// 0 to 1 while downloading.
  final double progress;

  /// Why it failed or is unsupported.
  final String message;

  bool get isInstalled => phase == ModelPhase.installed;

  @override
  List<Object?> get props => <Object?>[phase, progress, message];
}

/// What to tell the user before a download starts.
class DownloadCheck {
  const DownloadCheck({required this.onWifi, required this.enoughSpace, this.freeBytes});

  final bool onWifi;
  final bool enoughSpace;

  /// Null where the platform cannot tell.
  final int? freeBytes;
}

/// Downloads, checks and deletes on-device models.
abstract class ModelManager {
  Stream<Map<String, ModelState>> get changes;

  ModelState stateOf(String id);

  /// Reads what is installed. Call once at start.
  Future<void> refresh();

  Future<DownloadCheck> check(ModelSpec spec);

  /// Downloads and verifies [spec]. Throws on failure; the state then says why.
  Future<void> install(ModelSpec spec);

  Future<void> cancel(String id);

  Future<void> delete(String id);

  /// The folder holding a speech model's files, or null if it is not installed.
  String? speechModelDir(String id);

  /// The installed speech model users get: the accurate one if present, else the standard one.
  String? get preferredSpeechModel {
    for (final ModelSpec m in <ModelSpec>[ModelCatalog.whisperBase, ModelCatalog.whisperTiny]) {
      if (stateOf(m.id).isInstalled) return m.id;
    }
    return null;
  }
}
