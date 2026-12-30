import '../../domain/entities/scenario.dart';
import '../../domain/entities/speech_metrics.dart';

/// Says how a measurement did, so it never rests on a colour or a position alone.
String bandWord(MetricBand band) => switch (band) {
  MetricBand.good => 'On target',
  MetricBand.fair => 'Close',
  MetricBand.needsWork => 'Work on this',
};

String formatSeconds(double seconds) {
  final int s = seconds.round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// "Where you started, where you are, where you are going."
String structureLine(StructureFrame frame) {
  final Iterable<String> rest = frame.steps.skip(1).map((String s) => s.startsWith('I ') ? s : '${s[0].toLowerCase()}${s.substring(1)}');
  return '${<String>[frame.steps.first, ...rest].join(', ')}.';
}
