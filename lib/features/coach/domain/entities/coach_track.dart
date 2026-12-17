/// The two audiences of v1. A third (global professionals) is planned for later.
enum CoachTrack {
  student('Student', 'Placements, HR rounds, group discussions, presentations'),
  professional('Professional', 'Meetings, client calls, appraisals, updates to leadership');

  const CoachTrack(this.label, this.description);

  final String label;
  final String description;

  static CoachTrack fromName(String? name) => CoachTrack.values.firstWhere((CoachTrack t) => t.name == name, orElse: () => CoachTrack.student);
}
