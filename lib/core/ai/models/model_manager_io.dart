import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart' hide ModelCatalog, ModelFile, ModelSpec;
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'model_catalog.dart';
import 'model_manager.dart';

/// Speech models are plain files SpeakUp downloads to `<root>/<id>/`; a `.verified` marker is written once every file
/// matched its SHA-256. The language model goes through flutter_edge_ai's installer.
class ModelManagerIo extends ModelManager {
  ModelManagerIo({required Directory root, required bool languageModelSupported, String unsupportedReason = ''})
    : _root = root,
      _languageSupported = languageModelSupported,
      _unsupportedReason = unsupportedReason;

  final Directory _root;
  final bool _languageSupported;
  final String _unsupportedReason;
  final Map<String, ModelState> _states = <String, ModelState>{};
  final Map<String, bool> _cancelled = <String, bool>{};
  final Map<String, HttpClient> _clients = <String, HttpClient>{};
  final Map<String, Future<void>> _running = <String, Future<void>>{};
  final Map<String, CancelToken> _edgeTokens = <String, CancelToken>{};
  final StreamController<Map<String, ModelState>> _changes = StreamController<Map<String, ModelState>>.broadcast();

  @override
  Stream<Map<String, ModelState>> get changes => _changes.stream;

  @override
  ModelState stateOf(String id) => _states[id] ?? ModelState.notInstalled;

  void _set(String id, ModelState state) {
    if (_states[id] == state) return;
    _states[id] = state;
    _changes.add(Map<String, ModelState>.unmodifiable(_states));
  }

  Directory _dir(String id) => Directory('${_root.path}/$id');

  @override
  Future<void> refresh() async {
    for (final ModelSpec spec in ModelCatalog.all) {
      if (stateOf(spec.id).phase == ModelPhase.downloading) continue;
      if (spec.kind == ModelKind.speech) {
        _set(spec.id, File('${_dir(spec.id).path}/.verified').existsSync() ? const ModelState(ModelPhase.installed) : ModelState.notInstalled);
      } else if (!_languageSupported) {
        _set(spec.id, ModelState(ModelPhase.unsupported, message: _unsupportedReason));
      } else {
        bool installed = false;
        try {
          installed = await FlutterEdgeAi.isModelInstalled(spec.installName);
        } catch (_) {}
        _set(spec.id, installed ? const ModelState(ModelPhase.installed) : ModelState.notInstalled);
      }
    }
  }

  @override
  Future<DownloadCheck> check(ModelSpec spec) async {
    bool onWifi = false;
    try {
      final List<ConnectivityResult> net = await Connectivity().checkConnectivity();
      onWifi = net.contains(ConnectivityResult.wifi) || net.contains(ConnectivityResult.ethernet);
    } catch (_) {}
    int? free;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final double? mb = await DiskSpacePlus().getFreeDiskSpaceForPath(_root.path);
        if (mb != null) free = (mb * 1024 * 1024).round();
      } catch (_) {}
    }
    // Room for the file plus a margin for the operating system.
    final bool enough = free == null || free > spec.bytes + 500 * 1024 * 1024;
    return DownloadCheck(onWifi: onWifi, enoughSpace: enough, freeBytes: free);
  }

  @override
  Future<void> install(ModelSpec spec) async {
    final Future<void>? running = _running[spec.id];
    if (running != null) {
      // Two downloads would write into the same file.
      if (!(_cancelled[spec.id] ?? false)) return running;
      await running;
    }
    final Future<void> install = _running[spec.id] = _install(spec);
    try {
      await install;
    } finally {
      if (identical(_running[spec.id], install)) _running.remove(spec.id);
    }
  }

  Future<void> _install(ModelSpec spec) async {
    _cancelled[spec.id] = false;
    _set(spec.id, const ModelState(ModelPhase.downloading));
    try {
      if (spec.kind == ModelKind.language) {
        await _installLanguage(spec);
      } else {
        await _installSpeech(spec);
      }
      _set(spec.id, const ModelState(ModelPhase.installed));
    } catch (e) {
      final bool cancelled = _cancelled[spec.id] ?? false;
      _set(spec.id, cancelled ? ModelState.notInstalled : ModelState(ModelPhase.failed, message: _describe(e)));
      if (!cancelled) rethrow;
    }
  }

  Future<void> _installSpeech(ModelSpec spec) async {
    final Directory dir = _dir(spec.id);
    await dir.create(recursive: true);
    final File marker = File('${dir.path}/.verified');
    if (marker.existsSync()) marker.deleteSync();
    int done = 0;
    final HttpClient http = _clients[spec.id] = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      for (final ModelFile f in spec.files) {
        final File target = File('${dir.path}/${f.name}');
        if (target.existsSync() && target.lengthSync() == f.bytes && await _sha256Of(target) == f.sha256) {
          done += f.bytes;
          continue;
        }
        final File part = File('${target.path}.part');
        final HttpClientRequest request = await http.getUrl(Uri.parse(f.url));
        final HttpClientResponse response = await request.close();
        if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode} for ${f.name}');
        final IOSink sink = part.openWrite();
        final _DigestSink digestSink = _DigestSink();
        final ByteConversionSink hasher = sha256.startChunkedConversion(digestSink);
        try {
          await for (final List<int> chunk in response.timeout(const Duration(seconds: 60))) {
            if (_cancelled[spec.id] ?? false) throw const _Cancelled();
            sink.add(chunk);
            hasher.add(chunk);
            done += chunk.length;
            // Whole percents only: a chunk is a few kilobytes, and each change rebuilds the screens that show it.
            _set(spec.id, ModelState(ModelPhase.downloading, progress: (done * 100 ~/ spec.bytes).clamp(0, 100) / 100));
          }
        } finally {
          await sink.close();
        }
        hasher.close();
        if (digestSink.value.toString() != f.sha256) {
          await part.delete();
          throw FileSystemException('${f.name} did not match its checksum');
        }
        await part.rename(target.path);
      }
      await marker.writeAsString(DateTime.now().toIso8601String());
    } finally {
      _clients.remove(spec.id);
      http.close(force: true);
    }
  }

  Future<void> _installLanguage(ModelSpec spec) async {
    if (!_languageSupported) throw UnsupportedError(_unsupportedReason);
    final CancelToken token = CancelToken();
    _edgeTokens[spec.id] = token;
    try {
      await FlutterEdgeAi.installModelFromCatalog(
        LiteRtLmModels.gemma4E2bIt.generic,
      ).withProgress((int percent) => _set(spec.id, ModelState(ModelPhase.downloading, progress: percent / 100))).withCancelToken(token).install();
    } finally {
      _edgeTokens.remove(spec.id);
    }
  }

  @override
  Future<void> cancel(String id) async {
    _cancelled[id] = true;
    _edgeTokens[id]?.cancel('Cancelled by the user');
    // Without this, a download that has stopped moving would never notice.
    _clients[id]?.close(force: true);
  }

  @override
  Future<void> delete(String id) async {
    final ModelSpec? spec = ModelCatalog.byId(id);
    if (spec == null) return;
    if (spec.kind == ModelKind.speech) {
      final Directory dir = _dir(id);
      if (dir.existsSync()) await dir.delete(recursive: true);
    } else {
      await FlutterEdgeAi.uninstallModel(spec.installName);
    }
    _set(id, ModelState.notInstalled);
  }

  @override
  String? speechModelDir(String id) => stateOf(id).isInstalled ? _dir(id).path : null;

  static Future<String> _sha256Of(File f) async => (await sha256.bind(f.openRead()).first).toString();

  static String _describe(Object e) {
    if (e is SocketException || e is HttpException || e is TimeoutException) return 'The download stopped. Check your connection and try again.';
    if (e is FileSystemException) return e.message.contains('checksum') ? 'The download was damaged. Try again.' : 'Not enough space on the phone.';
    return 'The download failed. Try again.';
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

class _Cancelled implements Exception {
  const _Cancelled();
}
