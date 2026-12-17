import 'dart:async';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import '../models/model_catalog.dart' as catalog;
import '../text_generator.dart';

/// Gemma on the phone through LiteRT-LM. The model stays loaded between calls (it takes seconds to load) until [release].
class EdgeTextGenerator implements TextGenerator {
  EdgeTextGenerator({this.contextTokens = 4096});

  static bool _initialised = false;

  /// Registers the LiteRT-LM engine. Safe to call more than once.
  static Future<void> initialise() async {
    if (_initialised) return;
    await FlutterEdgeAi.initialize(inferenceEngines: const <InferenceEngineProvider>[LiteRtLmEngine()]);
    _initialised = true;
  }

  final int contextTokens;
  InferenceModel? _model;
  Future<InferenceModel>? _loading;

  @override
  String get modelId => catalog.ModelCatalog.gemma.id;

  Future<InferenceModel> _load() {
    if (_model != null) return Future<InferenceModel>.value(_model);
    return _loading ??= () async {
      try {
        await initialise();
        if (!await FlutterEdgeAi.isModelInstalled(catalog.ModelCatalog.gemma.installName)) {
          throw const ModelUnavailableException('The coach model is not downloaded.');
        }
        return _model = await FlutterEdgeAi.getActiveModel(maxTokens: contextTokens);
      } finally {
        _loading = null;
      }
    }();
  }

  Future<InferenceChat> _open(
    InferenceModel model, {
    required String system,
    required double temperature,
    required int maxOutputTokens,
    Map<String, Object?>? schema,
  }) async {
    if (schema != null) {
      try {
        return await model.openChat(
          systemInstruction: system,
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
          responseFormat: ResponseFormat.jsonSchema(schema),
        );
      } on ResponseFormatUnsupportedException {
        // This model cannot constrain its output to the schema; the prompt still asks for JSON and the parser checks it.
      }
    }
    return model.openChat(systemInstruction: system, temperature: temperature, maxOutputTokens: maxOutputTokens);
  }

  @override
  Future<String> generate(TextRequest request) async {
    final InferenceModel model = await _load();
    final InferenceChat chat = await _open(
      model,
      system: request.system,
      temperature: request.temperature,
      maxOutputTokens: request.maxOutputTokens,
      schema: request.jsonSchema,
    );
    try {
      await chat.addQueryChunk(Message.text(text: request.prompt, isUser: true));
      final StringBuffer out = StringBuffer();
      await for (final ModelResponse r in chat.generateChatResponseAsync()) {
        if (r is TextResponse) out.write(r.token);
      }
      return out.toString();
    } on IncompleteStructuredOutputException catch (e) {
      throw FormatException('incomplete answer: $e');
    } on NonConformingStructuredOutputException catch (e) {
      throw FormatException('answer did not match the schema: $e');
    } finally {
      await chat.close();
    }
  }

  @override
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256}) async {
    final InferenceModel model = await _load();
    final InferenceChat chat = await _open(model, system: system, temperature: temperature, maxOutputTokens: maxOutputTokens);
    return _EdgeChat(chat);
  }

  /// Frees the model's memory.
  Future<void> release() async {
    final InferenceModel? m = _model;
    _model = null;
    await m?.close();
  }
}

class _EdgeChat implements ChatSession {
  _EdgeChat(this._chat);

  final InferenceChat _chat;

  @override
  Stream<String> send(String userText) async* {
    await _chat.addQueryChunk(Message.text(text: userText, isUser: true));
    await for (final ModelResponse r in _chat.generateChatResponseAsync()) {
      if (r is TextResponse) yield r.token;
    }
  }

  @override
  Future<void> close() => _chat.close();
}
