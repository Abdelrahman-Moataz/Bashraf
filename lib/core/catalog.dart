import 'package:flutter/material.dart';

import 'api/models.dart';

/// The tags the browse grid offers. Values are Jamendo's own tag strings; the
/// labels are only for display.
const List<Tag> kGenres = [
  Tag('pop', 'Pop'),
  Tag('electronic', 'Electronic'),
  Tag('hiphop', 'Hip hop'),
  Tag('rock', 'Rock'),
  Tag('rnb', 'R&B'),
  Tag('soul', 'Soul'),
  Tag('jazz', 'Jazz'),
  Tag('classical', 'Classical'),
  Tag('folk', 'Folk'),
  Tag('ambient', 'Ambient'),
  Tag('dance', 'Dance'),
  Tag('latin', 'Latin'),
  Tag('filmscore', 'Film score'),
];

const List<Tag> kMoods = [
  Tag('happy', 'Happy'),
  Tag('energetic', 'Energetic'),
  Tag('calm', 'Calm'),
  Tag('romantic', 'Romantic'),
  Tag('sad', 'Sad'),
  Tag('dreamy', 'Dreamy'),
  Tag('epic', 'Epic'),
  Tag('groovy', 'Groovy'),
  Tag('dark', 'Dark'),
  Tag('peaceful', 'Peaceful'),
  Tag('uplifting', 'Uplifting'),
  Tag('nostalgic', 'Nostalgic'),
  Tag('relaxing', 'Cozy'),
];

/// Stable per-tag colour, so a genre tile always looks like itself.
List<Color> tagGradient(String tag) {
  var h = 0;
  for (final c in tag.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  final hue = (h % 360).toDouble();
  final a = HSLColor.fromAHSL(1, hue, 0.42, 0.30).toColor();
  final b = HSLColor.fromAHSL(1, (hue + 34) % 360, 0.55, 0.16).toColor();
  return [a, b];
}
