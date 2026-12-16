import 'package:flutter/material.dart';

/// Bashraf's visual language.
///
/// The app is built like a printed record catalogue: warm ink, paper type,
/// hairline rules, numbered sections, art as a plate rather than a card.
/// One accent, used only where something is alive (playing, active, a marker).
class BColor {
  const BColor._();

  /// Warm near-black. Not blue-black: it sits under paper type like ink.
  static const ink = Color(0xFF0B0908);
  static const inkRaised = Color(0xFF131110);
  static const surface = Color(0xFF171412);
  static const surfaceHigh = Color(0xFF1E1A17);

  /// Hairlines. Most structure in this app is a rule, not a shadow.
  static const line = Color(0xFF2C2621);
  static const lineSoft = Color(0x1AFFF3E0);

  /// Paper.
  static const text = Color(0xFFF2EDE2);
  static const textSoft = Color(0xB3F2EDE2);
  static const textMute = Color(0x6EF2EDE2);
  static const textFaint = Color(0x38F2EDE2);

  /// Brass. The single accent: a playing track, an active tab, a marker.
  static const brass = Color(0xFFD9A441);
  static const brassDim = Color(0x33D9A441);

  /// Kept for the wash fallback when a cover yields no colour.
  static const wash = Color(0xFF2A2420);
}

class BSpace {
  const BSpace._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double giant = 56;
  static const double colossus = 72;

  /// Page gutter.
  static const double gutter = 20;
}

/// Corners are cut, not rounded. A plate is a plate.
class BRadius {
  const BRadius._();
  static const double xs = 0;
  static const double sm = 1;
  static const double md = 2;
  static const double lg = 3;
  static const double xl = 4;
  static const double full = 999;
}

class Motion {
  const Motion._();

  static const Duration instant = Duration(milliseconds: 110);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration bloom = Duration(milliseconds: 520);

  static const Curve out = Cubic(0.22, 1, 0.36, 1);
  static const Curve outSharp = Cubic(0.16, 1, 0.3, 1);
  static const Curve inOut = Cubic(0.65, 0, 0.35, 1);

  static const Duration stagger = Duration(milliseconds: 45);
}
