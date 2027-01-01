@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager.dart';
import 'package:speakup/core/ai/models/model_manager_io.dart';

void main() {
  late HttpServer server;
  late Directory root;
  // 300 KB served in 10 KB writes with a pause between them, so the client gets many chunks rather than one.
  final Uint8List body = Uint8List.fromList(List<int>.generate(300 * 1024, (int i) => i % 251));

  setUp(() async {
    root = await Directory.systemTemp.createTemp('models_');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      request.response.contentLength = body.length;
      for (int i = 0; i < body.length; i += 10 * 1024) {
        request.response.add(body.sublist(i, i + 10 * 1024));
        await request.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await root.delete(recursive: true);
  });

  ModelSpec spec(String sha) => ModelSpec(
    id: 'test-model',
    title: 'Test model',
    description: '',
    kind: ModelKind.speech,
    bytes: body.length,
    files: <ModelFile>[ModelFile('model.onnx', 'http://127.0.0.1:${server.port}/model.onnx', body.length, sha)],
    speechType: SpeechModelType.whisper,
  );

  test('downloads, checks the checksum, and reports progress in whole percents', () async {
    final ModelManagerIo models = ModelManagerIo(root: root, languageModelSupported: false);
    final List<ModelState> seen = <ModelState>[];
    final StreamSubscription<Map<String, ModelState>> sub = models.changes.listen((Map<String, ModelState> m) => seen.add(m['test-model']!));
    addTearDown(sub.cancel);

    await models.install(spec(sha256.convert(body).toString()));
    await pumpEventQueue();

    expect(models.stateOf('test-model').isInstalled, isTrue);
    expect(File('${root.path}/test-model/model.onnx').readAsBytesSync(), body);
    // Progress moves in whole percents, so a download makes at most about a hundred changes however small its chunks.
    for (final ModelState m in seen.where((ModelState m) => m.phase == ModelPhase.downloading)) {
      expect(m.progress * 100, closeTo((m.progress * 100).roundToDouble(), 1e-9), reason: 'progress ${m.progress}');
    }
    expect(seen.where((ModelState m) => m.phase == ModelPhase.downloading).length, greaterThan(5), reason: 'too few chunks to test');
    expect(seen.length, lessThanOrEqualTo(103));
    for (int i = 1; i < seen.length; i++) {
      expect(seen[i], isNot(seen[i - 1]), reason: 'change $i repeats the one before');
    }
  });

  test('a file that does not match its checksum fails and is not kept', () async {
    final ModelManagerIo models = ModelManagerIo(root: root, languageModelSupported: false);

    await expectLater(models.install(spec('0' * 64)), throwsA(isA<FileSystemException>()));

    expect(models.stateOf('test-model').phase, ModelPhase.failed);
    expect(File('${root.path}/test-model/model.onnx').existsSync(), isFalse);
    expect(File('${root.path}/test-model/model.onnx.part').existsSync(), isFalse);
  });

  group('a download that stops moving', () {
    late HttpServer stuck;
    late int asked;

    setUp(() async {
      asked = 0;
      stuck = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      stuck.listen((HttpRequest request) async {
        asked++;
        request.response.contentLength = body.length;
        request.response.add(body.sublist(0, 20 * 1024));
        await request.response.flush();
      });
    });
    tearDown(() => stuck.close(force: true));

    ModelSpec stuckSpec() => ModelSpec(
      id: 'test-model',
      title: 'Test model',
      description: '',
      kind: ModelKind.speech,
      bytes: body.length,
      files: <ModelFile>[ModelFile('model.onnx', 'http://127.0.0.1:${stuck.port}/model.onnx', body.length, '0' * 64)],
      speechType: SpeechModelType.whisper,
    );

    test('can be cancelled, and then started again', () async {
      final ModelManagerIo models = ModelManagerIo(root: root, languageModelSupported: false);
      final Future<void> first = models.install(stuckSpec());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await models.cancel('test-model');
      await first.timeout(const Duration(seconds: 2));
      expect(models.stateOf('test-model').phase, ModelPhase.notInstalled);

      await models.install(spec(sha256.convert(body).toString()));
      expect(models.stateOf('test-model').isInstalled, isTrue);
    });

    test('is not downloaded a second time beside the first', () async {
      final ModelManagerIo models = ModelManagerIo(root: root, languageModelSupported: false);
      final Future<void> first = models.install(stuckSpec());
      await Future<void>.delayed(const Duration(milliseconds: 100));
      unawaited(models.install(stuckSpec()).catchError((Object _) {}));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(asked, 1);
      await models.cancel('test-model');
      await first.timeout(const Duration(seconds: 2));
    });
  });
}
