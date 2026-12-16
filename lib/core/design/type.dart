import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Three voices, used strictly:
/// Instrument Serif for names that deserve a moment, Inter for reading,
/// IBM Plex Mono for anything that is data: numbers, durations, labels, keys.
///
/// Every figure in the app is set in tabular numerals so a duration in a list
/// and the same duration on the player line up digit for digit, and a running
/// clock does not shuffle sideways as it counts.
class BType {
  const BType._();

  static const _ui = 'Inter';
  static const _display = 'InterDisplay';
  static const _serif = 'InstrumentSerif';
  static const _mono = 'PlexMono';

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  /// The masthead and the biggest names on a page.
  static const TextStyle serif = TextStyle(
    fontFamily: _serif,
    fontSize: 44,
    height: 1.0,
    letterSpacing: -0.6,
    color: BColor.text,
  );

  static const TextStyle serifSmall = TextStyle(
    fontFamily: _serif,
    fontSize: 30,
    height: 1.05,
    letterSpacing: -0.2,
    color: BColor.text,
  );

  static const TextStyle display = TextStyle(
    fontFamily: _display,
    fontSize: 26,
    height: 1.1,
    letterSpacing: -0.7,
    fontWeight: FontWeight.w600,
    color: BColor.text,
  );

  static const TextStyle title = TextStyle(
    fontFamily: _display,
    fontSize: 19,
    height: 1.15,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w600,
    color: BColor.text,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: _ui,
    fontSize: 16,
    height: 1.25,
    letterSpacing: -0.15,
    fontWeight: FontWeight.w500,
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
    fontSize: 14.5,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: BColor.text,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _ui,
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: BColor.textSoft,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: _ui,
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
  );

  /// Every label in the app is mono, upper case and tracked out.
  static const TextStyle key = TextStyle(
    fontFamily: _mono,
    fontSize: 10,
    height: 1.2,
    letterSpacing: 1.3,
    fontWeight: FontWeight.w500,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  static const TextStyle keyBright = TextStyle(
    fontFamily: _mono,
    fontSize: 10,
    height: 1.2,
    letterSpacing: 1.3,
    fontWeight: FontWeight.w500,
    color: BColor.text,
    fontFeatures: _tabular,
  );

  static const TextStyle mono = TextStyle(
    fontFamily: _mono,
    fontSize: 12,
    height: 1.3,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  static const TextStyle monoSmall = TextStyle(
    fontFamily: _mono,
    fontSize: 10.5,
    height: 1.3,
    letterSpacing: 0.3,
    fontWeight: FontWeight.w400,
    color: BColor.textMute,
    fontFeatures: _tabular,
  );

  /// Numbers in a table: fixed width so columns line up.
  static const TextStyle index = TextStyle(
    fontFamily: _mono,
    fontSize: 11,
    height: 1.2,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w400,
    color: BColor.textFaint,
    fontFeatures: _tabular,
  );

  /// Kept for older call sites.
  static const TextStyle eyebrow = key;
  static const TextStyle time = mono;
  static const TextStyle trackNumber = index;
}
