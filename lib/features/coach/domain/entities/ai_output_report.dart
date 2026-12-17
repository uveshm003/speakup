import 'package:equatable/equatable.dart';

enum AiReportReason {
  wrong('Wrong or made up'),
  harmful('Offensive or harmful'),
  unhelpful('Not useful'),
  other('Something else');

  const AiReportReason(this.label);

  final String label;

  static AiReportReason fromName(String? name) => values.firstWhere((AiReportReason r) => r.name == name, orElse: () => other);
}

/// A user's report about something the AI wrote: kept on the phone, and shared with the developer only when the user
/// chooses to.
class AiOutputReport extends Equatable {
  const AiOutputReport({
    required this.id,
    required this.createdAt,
    required this.kind,
    required this.model,
    required this.promptVersion,
    required this.reason,
    required this.content,
    this.note = '',
  });

  factory AiOutputReport.fromJson(Map<String, dynamic> json) => AiOutputReport(
    id: json['id'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    kind: json['kind'] as String,
    model: json['model'] as String? ?? '',
    promptVersion: json['promptVersion'] as String? ?? '',
    reason: AiReportReason.fromName(json['reason'] as String?),
    content: json['content'] as String? ?? '',
    note: json['note'] as String? ?? '',
  );

  final String id;
  final DateTime createdAt;

  /// feedback, scenario or roleplay.
  final String kind;
  final String model;
  final String promptVersion;
  final AiReportReason reason;

  /// The AI output as shown, as text.
  final String content;
  final String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'kind': kind,
    'model': model,
    'promptVersion': promptVersion,
    'reason': reason.name,
    'content': content,
    'note': note,
  };

  /// For the share sheet.
  String toShareText() =>
      'SpeakUp AI report\nKind: $kind\nModel: $model\nPrompt: $promptVersion\nReason: ${reason.label}\n'
      '${note.isEmpty ? '' : 'Note: $note\n'}Date: ${createdAt.toIso8601String()}\n\n$content';

  @override
  List<Object?> get props => <Object?>[id, createdAt, kind, model, promptVersion, reason, content, note];
}
