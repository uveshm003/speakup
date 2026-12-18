// Phase 0 speech spike (T-01): compares the speech models on real takes, on a real phone.
//
// 1. Put pairs of `<name>.wav` (16 kHz mono) and `<name>.txt` (what was said, fillers included) in a folder.
// 2. Install a debug build once (flutter run), then copy the folder into the app's files:
//      adb push <folder> /data/local/tmp/stt-spike
//      adb shell run-as com.uveshmenpur.speakup cp -r /data/local/tmp/stt-spike files/
// 3. flutter test integration_test/stt_spike_test.dart -d <device>
// 4. The report prints between REPORT_JSON_BEGIN and REPORT_JSON_END, and stays in files/stt-spike/report.json.
//
// Models download on first run (about 550 MB for all three). See docs/phase-0-speech-spike.md.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speakup/core/ai/models/model_catalog.dart';
import 'package:speakup/core/ai/models/model_manager_io.dart';
import 'package:speakup/core/ai/speech/sherpa_speech_analyzer.dart';
import 'package:speakup/core/ai/speech_analyzer.dart';

import 'wer.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('speech models on the takes in stt-spike/', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final Directory support = await getApplicationSupportDirectory();
      final Directory dir = Directory('${support.path}/stt-spike');
      final List<File> wavs = dir.existsSync()
          ? (dir.listSync().whereType<File>().where((File f) => f.path.endsWith('.wav')).toList()..sort((File a, File b) => a.path.compareTo(b.path)))
          : <File>[];
      expect(wavs, isNotEmpty, reason: 'Push .wav and .txt pairs to ${dir.path} first.');

      final ModelManagerIo models = ModelManagerIo(root: Directory('${support.path}/coach/models'), languageModelSupported: false);
      await models.refresh();
      final SherpaSpeechAnalyzer analyzer = SherpaSpeechAnalyzer(models: models, workDir: Directory('${support.path}/coach'));
      const List<String> only = String.fromEnvironment('STT_MODELS') == '' ? <String>[] : <String>[String.fromEnvironment('STT_MODELS')];
      final List<ModelSpec> candidates = ModelCatalog.speech.where((ModelSpec m) => only.isEmpty || only.first.split(',').contains(m.id)).toList();

      final List<Map<String, Object?>> rows = <Map<String, Object?>>[];
      for (final ModelSpec m in candidates) {
        if (!models.stateOf(m.id).isInstalled) {
          // ignore: avoid_print
          print('Downloading ${m.id} (${m.sizeLabel})…');
          await models.install(m);
        }
        double werSum = 0, keptSum = 0, audioSeconds = 0, workSeconds = 0;
        for (final File wav in wavs) {
          final File txt = File(wav.path.replaceAll(RegExp(r'\.wav$'), '.txt'));
          final String reference = txt.existsSync() ? txt.readAsStringSync() : '';
          final Stopwatch sw = Stopwatch()..start();
          final SpeechAnalysis a = await analyzer.analyse(wav.path, sttModelId: m.id);
          sw.stop();
          final double wer = wordErrorRate(reference, a.transcript.text);
          final double kept = fillersKept(reference, a.transcript.text);
          werSum += wer;
          keptSum += kept;
          audioSeconds += a.durationSeconds;
          workSeconds += sw.elapsedMilliseconds / 1000;
          rows.add(<String, Object?>{
            'model': m.id,
            'take': wav.uri.pathSegments.last,
            'wer': double.parse(wer.toStringAsFixed(3)),
            'fillersKept': double.parse(kept.toStringAsFixed(2)),
            'seconds': a.durationSeconds,
            'analysisSeconds': sw.elapsedMilliseconds / 1000,
            'heard': a.transcript.text,
            'timed': a.transcript.words.isNotEmpty && a.transcript.words.last.end > 0,
          });
        }
        final int n = wavs.length;
        rows.add(<String, Object?>{
          'model': m.id,
          'take': 'ALL',
          'wer': double.parse((werSum / n).toStringAsFixed(3)),
          'fillersKept': double.parse((keptSum / n).toStringAsFixed(2)),
          'realTimeFactor': double.parse((workSeconds / audioSeconds).toStringAsFixed(3)),
        });
        // ignore: avoid_print
        print(
          '${m.id}: WER ${(werSum / n * 100).toStringAsFixed(1)}%, fillers kept ${(keptSum / n * 100).round()}%, '
          '${(workSeconds / audioSeconds).toStringAsFixed(2)}× real time',
        );
      }
      final String report = const JsonEncoder.withIndent('  ').convert(rows);
      File('${dir.path}/report.json').writeAsStringSync(report);
      // ignore: avoid_print
      print('REPORT_JSON_BEGIN\n$report\nREPORT_JSON_END');
      expect(rows.where((Map<String, Object?> r) => r['take'] == 'ALL'), hasLength(candidates.length));
    });
  });
}
