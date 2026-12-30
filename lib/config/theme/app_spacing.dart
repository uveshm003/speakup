abstract final class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 56;

  /// The smallest thing anyone has to hit with a finger.
  static const double touch = 48;

  /// Windows wider than this get the side list instead of the bottom one.
  static const double wideBreakpoint = 768;

  /// Panes wider than this have room for a card's notes beside it.
  static const double notesBreakpoint = 960;
}
