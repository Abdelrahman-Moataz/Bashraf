import 'package:flutter/material.dart';

/// Bashraf's visual language: cards and colour.
///
/// A near-black blue page, one violet accent, rounded surfaces and a big
/// target on every row. The structure of the app (browse, search, library,
/// player) is unchanged; this layer only decides how it looks and how big the
/// things you press are.
class BColor {
  const BColor._();

  /// The page: near-black, not blue-black.
  static const ink = Color(0xFF0A0A0A);
  static const inkRaised = Color(0xFF121212);

  /// Surfaces, used sparingly: a raised strip, a search field, a chip.
  static const surface = Color(0xFF181818);
  static const surfaceHigh = Color(0xFF242424);

  /// Separators.
  static const line = Color(0xFF2A2A2A);
  static const lineSoft = Color(0x14FFFFFF);

  /// Type.
  static const text = Color(0xFFFFFFFF);
  static const textSoft = Color(0xFFD6D6D6);
  static const textMute = Color(0xFFA7A7A7);
  static const textFaint = Color(0xFF6A6A6A);

  /// One green, and nothing else competes with it.
  static const accent = Color(0xFF22D07A);
  static const accentSoft = Color(0x1F22D07A);
  static const accentDim = Color(0x4D22D07A);

  /// The old name for the accent, kept so older call sites stay in one place.
  static const brass = accent;
  static const brassDim = accentDim;

  /// The wash behind the player when a cover yields no colour.
  static const wash = Color(0xFF1F1F1F);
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
  static const double gutter = 16;
}

/// Small radii: artwork is barely rounded, cards sit in rows without shadows.
class BRadius {
  const BRadius._();
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 10;
  static const double xl = 12;
  static const double full = 999;
}

/// The measurements that make the app easy to use: one place to change them.
class BSize {
  const BSize._();

  /// A row you can hit without looking.
  static const double row = 64;

  /// Artwork in a row.
  static const double rowArt = 48;

  /// The play target on a row, and the smallest round button anywhere.
  static const double tap = 44;

  /// The transport on the player.
  static const double transport = 68;

  /// The nav bar's height, above the safe area.
  static const double navBar = 56;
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

/// No card shadows anywhere: depth comes from the surface, not from a drop.
const List<BoxShadow> kCardShadow = [];
const List<BoxShadow> kSoftShadow = [];
