import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Two voices, used strictly: Inter Display for names that deserve a moment,
/// Inter for everything you read, Inter with tabular figures for anything that
/// is data: numbers, durations, counters.
///
/// The old serif and mono styles keep their names so every call site moved in
/// one step, but they now resolve to the same family. Nothing here is smaller
/// than 11 points, which is the floor that made the last skin hard to read.
class BType {
  const BType._();

  static const _ui = 'Inter';
  static const _display = 'InterDisplay';

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  /// The biggest name on a page: a track on the player, an artist, a genre.
  static const TextStyle serif = TextStyle(
    fontFamily: _display,
    fontSize: 34,
    height: 1.1,
    letterSpacing: -1.0,
    fontWeight: FontWeight.w700,
    color: BColor.text,
  );

  /// A name in a row or on a card.
  static const TextStyle serifSmall = TextStyle(
    fontFamily: _display,
    fontSize: 20,
    height: 1.2,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w600,
    color: BColor.text,
  );

  /// A page's own title.
  static const TextStyle display = TextStyle(
    fontFamily: _display,
    fontSize: 28,
    height: 1.15,
    letterSpacing: -0.8,
    fontWeight: FontWeight.w700,
    color: BColor.text,
  );

  /// A section head.
  static const TextStyle title = TextStyle(
    fontFamily: _display,
    fontSize: 20,
    height: 1.2,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w700,
    color: BColor.text,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    height: 1.3,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: BColor.text,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _ui,
    fontSize: 14.5,
    height: 1.45,
    letterSpacing: -0.05,
    fontWeight: FontWeight.w400,
    color: BColor.textSoft,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: _ui,
    fontSize: 15,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: BColor.text,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _ui,
    fontSize: 13.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: BColor.textSoft,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: _ui,
    fontSize: 12.5,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
  );

  /// Small labels. Sans, not mono, and tracked only slightly: a chip, not a
  /// printed key.
  static const TextStyle key = TextStyle(
    fontFamily: _ui,
    fontSize: 11.5,
    height: 1.2,
    letterSpacing: 0.3,
    fontWeight: FontWeight.w600,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  static const TextStyle keyBright = TextStyle(
    fontFamily: _ui,
    fontSize: 11.5,
    height: 1.2,
    letterSpacing: 0.3,
    fontWeight: FontWeight.w600,
    color: BColor.text,
    fontFeatures: _tabular,
  );

  /// Numbers: durations, counters, positions.
  static const TextStyle mono = TextStyle(
    fontFamily: _ui,
    fontSize: 12.5,
    height: 1.3,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  static const TextStyle monoSmall = TextStyle(
    fontFamily: _ui,
    fontSize: 12,
    height: 1.3,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  /// A position in a list.
  static const TextStyle index = TextStyle(
    fontFamily: _ui,
    fontSize: 12,
    height: 1.2,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: BColor.textFaint,
    fontFeatures: _tabular,
  );

  /// The second line of a row: artist, album, a source. Sentence case.
  static const TextStyle meta = TextStyle(
    fontFamily: _ui,
    fontSize: 12.5,
    height: 1.25,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  /// Kept for older call sites.
  static const TextStyle eyebrow = key;
  static const TextStyle time = mono;
  static const TextStyle trackNumber = index;
}
