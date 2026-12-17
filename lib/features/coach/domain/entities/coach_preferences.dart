import 'package:equatable/equatable.dart';

/// The user's privacy and storage choices for the coach.
class CoachPreferences extends Equatable {
  const CoachPreferences({this.keepRecordings = false, this.cloudConsentVersion = 0});

  factory CoachPreferences.fromJson(Map<String, dynamic> json) =>
      CoachPreferences(keepRecordings: json['keepRecordings'] as bool? ?? false, cloudConsentVersion: json['cloudConsentVersion'] as int? ?? 0);

  /// The version of the cloud consent text. Bump it when what is sent or who processes it changes, so users agree again.
  static const int currentCloudConsentVersion = 1;

  /// Off by default: only the transcript and scores are kept, and the audio is deleted after analysis.
  final bool keepRecordings;

  /// The consent version the user agreed to; 0 means never. Audio and transcripts leave the phone only when this is current.
  final int cloudConsentVersion;

  bool get hasCloudConsent => cloudConsentVersion >= currentCloudConsentVersion;

  CoachPreferences copyWith({bool? keepRecordings, int? cloudConsentVersion}) =>
      CoachPreferences(keepRecordings: keepRecordings ?? this.keepRecordings, cloudConsentVersion: cloudConsentVersion ?? this.cloudConsentVersion);

  Map<String, dynamic> toJson() => <String, dynamic>{'keepRecordings': keepRecordings, 'cloudConsentVersion': cloudConsentVersion};

  @override
  List<Object?> get props => <Object?>[keepRecordings, cloudConsentVersion];
}
