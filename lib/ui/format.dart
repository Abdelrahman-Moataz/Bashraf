/// Clock formatting that never shows a negative or a dangling hour.
String clock(Duration d) {
  final total = d.inSeconds;
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  if (m >= 60) {
    final h = m ~/ 60;
    return '$h:${(m % 60).toString().padLeft(2, '0')}:$s';
  }
  return '$m:$s';
}

/// "1 hr 4 min", for album lengths.
String longLength(Duration d) {
  final m = d.inMinutes;
  if (m < 60) return '$m min';
  return '${m ~/ 60} hr ${m % 60} min';
}

/// Tag values arrive as one lowercase word ("singersongwriter"). Give them
/// their spaces back for display without inventing a translation table.
String humanTag(String raw) {
  const known = {
    'singersongwriter': 'Singer-songwriter',
    'filmscore': 'Film score',
    'rnb': 'R&B',
    'hiphop': 'Hip hop',
    'electropop': 'Electropop',
    'newage': 'New age',
    'afropop': 'Afro pop',
    'afrobeat': 'Afrobeat',
    'edm': 'EDM',
    'dancepop': 'Dance pop',
    'poprock': 'Pop rock',
    'countryrock': 'Country rock',
    'deephouse': 'Deep house',
    'indiepop': 'Indie pop',
    'synthpop': 'Synth pop',
    'electrofunk': 'Electro funk',
    'vocalinstrumental': 'Vocal',
  };
  final hit = known[raw.toLowerCase()];
  if (hit != null) return hit;
  if (raw.isEmpty) return raw;
  return raw[0].toUpperCase() + raw.substring(1);
}
