import 'dart:async';

enum RoleplaySpeaker { partner, user }

class RoleplayLine {
  const RoleplayLine(this.speaker, this.text);

  final RoleplaySpeaker speaker;
  final String text;

  Map<String, dynamic> toJson() => <String, dynamic>{'who': speaker.name, 'text': text};

  factory RoleplayLine.fromJson(Map<String, dynamic> json) =>
      RoleplayLine(json['who'] == 'user' ? RoleplaySpeaker.user : RoleplaySpeaker.partner, json['text'] as String? ?? '');
}

enum RoleplayStatus {
  connecting,

  /// Push-to-talk: waiting for the user to hold the button. Real-time: the line is open and listening.
  ready,
  listening,
  thinking,
  partnerSpeaking,
  ended,
}

class RoleplayState {
  const RoleplayState({
    this.status = RoleplayStatus.connecting,
    this.lines = const <RoleplayLine>[],
    this.seconds = 0,
    this.error = '',
    this.notice = '',
  });

  final RoleplayStatus status;
  final List<RoleplayLine> lines;

  /// Time on the call, which real-time roleplay counts against the monthly minutes.
  final double seconds;

  /// Set when the conversation could not go on.
  final String error;

  /// A passing message, such as "Didn't catch that".
  final String notice;

  RoleplayState copyWith({RoleplayStatus? status, List<RoleplayLine>? lines, double? seconds, String? error, String? notice}) => RoleplayState(
    status: status ?? this.status,
    lines: lines ?? this.lines,
    seconds: seconds ?? this.seconds,
    error: error ?? this.error,
    notice: notice ?? '',
  );
}

/// The other side of a roleplay. Push-to-talk partners need [startTalking] and [stopTalking]; real-time partners listen all
/// the time and ignore them.
abstract class RoleplayPartner {
  bool get pushToTalk;

  Stream<RoleplayState> get states;

  RoleplayState get state;

  Future<void> start();

  Future<void> startTalking();

  Future<void> stopTalking();

  Future<void> end();
}
