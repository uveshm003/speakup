import 'package:objectbox/objectbox.dart';

/// A take as ObjectBox stores it. Nested data is JSON; a few numbers are copied out so progress queries stay cheap.
@Entity()
class CoachTakeEntity {
  CoachTakeEntity({
    this.id = 0,
    required this.takeId,
    required this.scenarioId,
    required this.scenarioTitle,
    required this.track,
    required this.frame,
    required this.createdAt,
    required this.durationSeconds,
    required this.status,
    this.audioPath,
    this.transcriptJson,
    this.speechJson,
    this.metricsJson,
    this.reportJson,
    this.wordsPerMinute = 0,
    this.fillerCount = 0,
    this.metricsVersion = 0,
    this.engine = '',
  });

  @Id()
  int id;

  @Unique()
  String takeId;
  @Index()
  String scenarioId;
  String scenarioTitle;
  String track;
  String frame;
  @Property(type: PropertyType.date)
  DateTime createdAt;
  double durationSeconds;
  String status;
  String? audioPath;
  String? transcriptJson;
  String? speechJson;
  String? metricsJson;
  String? reportJson;
  double wordsPerMinute;
  int fillerCount;
  int metricsVersion;
  String engine;
}
