/// A request to a language model. The same request goes to the on-phone and the cloud model.
class TextRequest {
  const TextRequest({required this.prompt, this.system = '', this.jsonSchema, this.maxOutputTokens = 1024, this.temperature = 0.2});

  final String system;
  final String prompt;

  /// When set, the model must answer with one JSON value matching this schema.
  final Map<String, Object?>? jsonSchema;
  final int maxOutputTokens;

  /// Low by default: feedback should mean the same thing every time.
  final double temperature;
}

/// Token counts of one call, logged to set the Pro price from real numbers.
class TokenUsage {
  const TokenUsage({required this.model, required this.inputTokens, required this.outputTokens, required this.at});

  final String model;
  final int inputTokens;
  final int outputTokens;
  final DateTime at;
}

/// A model that writes text: Gemma on the phone, or Gemini in the cloud.
abstract class TextGenerator {
  /// For example `gemma-4-e2b-it` or `gemini-2.5-flash`. Saved with every report.
  String get modelId;

  Future<String> generate(TextRequest request);

  /// A conversation that keeps its own history, for the roleplay partner.
  Future<ChatSession> openChat({required String system, double temperature = 0.7, int maxOutputTokens = 256});
}

abstract class ChatSession {
  /// Sends what the user said and streams the reply as it is written.
  Stream<String> send(String userText);

  Future<void> close();
}

/// Thrown when a model is not installed, not configured, or cannot run on this device.
class ModelUnavailableException implements Exception {
  const ModelUnavailableException(this.message);

  final String message;

  @override
  String toString() => 'ModelUnavailableException: $message';
}
