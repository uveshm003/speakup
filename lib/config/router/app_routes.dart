/// Canonical route paths for GoRouter.
abstract final class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // Practice
  static const String home = '/home';
  static const String cardDraw = '/home/card-draw';
  static const String cardDetail = '/home/card-detail';
  static const String timerSetup = '/home/timer-setup';
  static const String activePractice = '/home/active-practice';
  static const String sessionEnd = '/home/session-end';
  static const String settings = '/settings';

  // Coach
  static const String coach = '/coach';
  static const String coachSetup = '/coach/setup';
  static const String coachScenarios = '/coach/scenarios';
  static const String coachRecord = '/coach/record';
  static const String coachTake = '/coach/take';
  static const String coachRoleplay = '/coach/roleplay';
  static const String coachSettings = '/coach/settings';
  static const String coachPro = '/coach/pro';

  // Library
  static const String topics = '/library/topics';
  static const String saved = '/library/saved';
  static const String myCards = '/library/my-cards';
  static const String categoryDetail = '/library/my-cards/detail';
  static const String createCard = '/library/my-cards/create-card';
  static const String challenges = '/library/challenges';
  static const String challengeDetail = '/library/challenges/detail';

  // Progress
  static const String sessions = '/progress/sessions';
  static const String calendar = '/progress/calendar';
  static const String coachTakes = '/progress/coach-takes';

  /// Draws from one topic, one level, or everything.
  static String drawFrom({String? category, String? difficulty}) =>
      Uri(path: cardDraw, queryParameters: <String, String>{'category': ?category, 'difficulty': ?difficulty}).toString();
}
