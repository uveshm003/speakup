import 'package:flutter_test/flutter_test.dart';
import 'package:speakup/features/coach/domain/entities/coach_profile.dart';
import 'package:speakup/features/coach/domain/entities/coach_track.dart';

void main() {
  final DateTime today = DateTime(2026, 12, 18, 21, 30);
  CoachProfile withEvent(DateTime? date, {String event = 'Campus placement interview'}) =>
      CoachProfile(track: CoachTrack.student, upcomingEvent: event, eventDate: date);

  test('days to the event count calendar days, whatever the time', () {
    expect(withEvent(DateTime(2026, 12, 18)).daysToEvent(today), 0);
    expect(withEvent(DateTime(2026, 12, 19)).daysToEvent(today), 1);
    expect(withEvent(DateTime(2027, 1, 4)).daysToEvent(today), 17);
  });

  test('no countdown once the event has passed, with no date, or with no event', () {
    expect(withEvent(DateTime(2026, 12, 17)).daysToEvent(today), isNull);
    expect(withEvent(null).daysToEvent(today), isNull);
    expect(withEvent(DateTime(2026, 12, 20), event: '').daysToEvent(today), isNull);
  });
}
