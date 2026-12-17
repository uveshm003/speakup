/// One file of a downloadable model, pinned to a commit and checked against its SHA-256 after download.
class ModelFile {
  const ModelFile(this.name, this.url, this.bytes, this.sha256);

  final String name;
  final String url;
  final int bytes;
  final String sha256;
}

enum ModelKind { speech, language }

/// How a speech model is wired into sherpa-onnx.
enum SpeechModelType { whisper, moonshine }

class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.bytes,
    this.files = const <ModelFile>[],
    this.speechType,
    this.experimental = false,
    this.installName = '',
  });

  /// Stable id, saved with every transcript and report: for example `whisper-tiny.en`.
  final String id;
  final String title;
  final String description;
  final ModelKind kind;
  final int bytes;

  /// Speech models: the files SpeakUp downloads itself.
  final List<ModelFile> files;
  final SpeechModelType? speechType;

  /// Phase 0 candidates: shown in the speech-model comparison, not offered to users.
  final bool experimental;

  /// Language models: the file name flutter_edge_ai installs it under.
  final String installName;

  String get sizeLabel => bytes >= 1 << 30 ? '${(bytes / (1 << 30)).toStringAsFixed(1)} GB' : '${(bytes / (1 << 20)).round()} MB';
}

abstract final class ModelCatalog {
  static const String _whisperTiny = 'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-tiny.en/resolve/d026532c022fa99fd789d6b32446a1df7b6bfc43';
  static const String _whisperBase = 'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-base.en/resolve/59eea950fc76df2453efb57e6c0fd334548e8ffe';
  static const String _moonshineBase =
      'https://huggingface.co/csukuangfj/sherpa-onnx-moonshine-base-en-int8/resolve/052b0798ad1bf046a140fdd4efcd9426530fa3f5';
  static const String _whisperTokensSha = '306cd27f03c1a714eca7108e03d66b7dc042abe8c258b44c199a7ed9838dd930';

  static const ModelSpec whisperTiny = ModelSpec(
    id: 'whisper-tiny.en',
    title: 'Speech model',
    description: 'Turns your takes into text on the phone, for pace, fillers and feedback.',
    kind: ModelKind.speech,
    speechType: SpeechModelType.whisper,
    bytes: 12937772 + 89853865 + 835554,
    files: <ModelFile>[
      ModelFile(
        'encoder.onnx',
        '$_whisperTiny/tiny.en-encoder.int8.onnx',
        12937772,
        '0ce578b827c94a961aacb8fa14b02f096504b337e5c94be37c36238cbe3e8bc6',
      ),
      ModelFile(
        'decoder.onnx',
        '$_whisperTiny/tiny.en-decoder.int8.onnx',
        89853865,
        '06c0e6ff6348d427e51839219d1c886c18cfdf411e629e33f5e1679bff9c1527',
      ),
      ModelFile('tokens.txt', '$_whisperTiny/tiny.en-tokens.txt', 835554, _whisperTokensSha),
    ],
  );

  static const ModelSpec whisperBase = ModelSpec(
    id: 'whisper-base.en',
    title: 'Speech model, more accurate',
    description: 'Hears accents and fast speech better, but is larger and slower.',
    kind: ModelKind.speech,
    speechType: SpeechModelType.whisper,
    bytes: 29120534 + 130669978 + 835554,
    files: <ModelFile>[
      ModelFile(
        'encoder.onnx',
        '$_whisperBase/base.en-encoder.int8.onnx',
        29120534,
        'ef6b936f4c9b1d90a3b68634b60c4ed8576b26172b33c2535ec0e933c9edb823',
      ),
      ModelFile(
        'decoder.onnx',
        '$_whisperBase/base.en-decoder.int8.onnx',
        130669978,
        'f7162ad6db2dbef16cfaeaa7f945b9d7dd9c1b8d472f6aca82f2273d185e4d41',
      ),
      ModelFile('tokens.txt', '$_whisperBase/base.en-tokens.txt', 835554, _whisperTokensSha),
    ],
  );

  static const ModelSpec moonshineBase = ModelSpec(
    id: 'moonshine-base.en',
    title: 'Moonshine base (test)',
    description: 'Phase 0 candidate.',
    kind: ModelKind.speech,
    speechType: SpeechModelType.moonshine,
    experimental: true,
    bytes: 14077290 + 50311494 + 122120451 + 99983837 + 436688,
    files: <ModelFile>[
      ModelFile('preprocess.onnx', '$_moonshineBase/preprocess.onnx', 14077290, 'ffa630d395c5ccf76f5d4954be5b882df76aaf6491519ec01fd82ea7a3819fb2'),
      ModelFile('encode.onnx', '$_moonshineBase/encode.int8.onnx', 50311494, '7e38770f776f2e5583a53b052936005df2ba5c833d7e09c2a5fd796b94bf73e2'),
      ModelFile(
        'uncached_decode.onnx',
        '$_moonshineBase/uncached_decode.int8.onnx',
        122120451,
        'c01f4b35093bcac20d352d23a75a539e772964579f9d024a90e5e6f09cae9987',
      ),
      ModelFile(
        'cached_decode.onnx',
        '$_moonshineBase/cached_decode.int8.onnx',
        99983837,
        '2db74e51cedf64a8b1be3c8192e0bb5e4923af0e90bd9e87f8e8771873f8ea03',
      ),
      ModelFile('tokens.txt', '$_moonshineBase/tokens.txt', 436688, '1165c2aeb9f72f457a83be2d459a09054f27490acd9b41bd43794dfd25e296ea'),
    ],
  );

  /// Gemma 4 E2B, Apache 2.0, installed through flutter_edge_ai's pinned catalog entry (it checks the SHA-256 itself).
  static const ModelSpec gemma = ModelSpec(
    id: 'gemma-4-e2b-it',
    title: 'Coach model',
    description: 'Writes feedback, scenarios and the roleplay partner on the phone. Works offline.',
    kind: ModelKind.language,
    bytes: 2588147712,
    installName: 'gemma-4-E2B-it.litertlm',
  );

  static const List<ModelSpec> all = <ModelSpec>[whisperTiny, whisperBase, moonshineBase, gemma];

  static List<ModelSpec> get speech => all.where((ModelSpec m) => m.kind == ModelKind.speech).toList();

  static ModelSpec? byId(String id) => all.where((ModelSpec m) => m.id == id).firstOrNull;
}
