import 'package:dio/dio.dart';

import 'models.dart';

/// Audius: the second shelf.
///
/// Jamendo carries almost no Arabic material and its search does not index
/// Arabic script at all. Audius is artist-uploaded, needs no key, and does
/// answer Arabic queries, so it is where that material lives.
///
/// Being artist-uploaded is also its problem: re-uploads of other people's
/// records arrive through the same endpoint as originals, so this client
/// filters as much as it fetches, and says what it dropped.
class AudiusResults {
  const AudiusResults({
    required this.tracks,
    required this.seen,
    required this.dropped,
  });

  final List<Track> tracks;
  final int seen;
  final int dropped;

  static const empty = AudiusResults(tracks: [], seen: 0, dropped: 0);
}

class Audius {
  Audius._();
  static final Audius instance = Audius._();

  static const _base = 'https://discoveryprovider.audius.co/v1';
  static const _app = 'Bashraf';
  static const String idPrefix = 'audius:';

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 16),
  ));

  /// The same word is written several ways. حبيبى and حبيبي are one query once
  /// the marks and the letter shapes are unified, which is what the catalogue
  /// behind this needs before it will match either.
  static String normalise(String q) {
    var s = q;
    s = s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
    s = s.replaceAll('\u0640', '');
    s = s.replaceAll(RegExp('[أإآٱ]'), 'ا');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    return s.trim();
  }

  /// Markers of a re-upload rather than an original: download-site names in a
  /// title, channel boilerplate, and the phrasing of a reposted video.
  static final List<RegExp> _ripMarkers = [
    RegExp(r'y2meta|yt1s|tomp3|ytmp3|ssyoutube|savefrom|y2mate|mp3juices|320\s?kbps',
        caseSensitive: false),
    RegExp(r'subscribe for more|subscribe to (my|the) channel|follow (me )?on instagram',
        caseSensitive: false),
    RegExp(r'official (music )?video|lyrics? video|full ?song|remix\s*\|',
        caseSensitive: false),
    RegExp(r'تحميل|اغنية عرب|أغنية عرب|mp3\s*تحميل', caseSensitive: false),
  ];

  static const _ripUploaders = {
    'jsm tools',
    'arabic remix',
    'music library',
  };

  bool _isRip(Map<String, dynamic> t) {
    final title = '${t['title'] ?? ''}';
    final user = ((t['user'] as Map?)?['name'] ?? '').toString();
    final desc = '${t['description'] ?? ''}';
    if (_ripUploaders.contains(user.toLowerCase().trim())) return true;
    final hay = '$title\n$user';
    for (final r in _ripMarkers) {
      if (r.hasMatch(hay)) return true;
    }
    // A description that advertises a video site is a repost of one.
    if (RegExp(r'youtube\.com|youtu\.be', caseSensitive: false).hasMatch(desc)) {
      return true;
    }
    return false;
  }

  bool _playable(Map<String, dynamic> t) {
    if (t['is_streamable'] == false) return false;
    if (t['is_delete'] == true) return false;
    if (t['is_available'] == true) return true;
    return t['is_available'] == null;
  }

  Future<AudiusResults> search(String query, {int limit = 20}) async {
    final q = normalise(query);
    if (q.isEmpty) return AudiusResults.empty;
    final res = await _dio.get<Map<String, dynamic>>(
      '$_base/tracks/search',
      queryParameters: {'query': q, 'app_name': _app, 'limit': limit},
    );
    final rows = ((res.data?['data'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final out = <Track>[];
    var dropped = 0;
    for (final r in rows) {
      if (!_playable(r) || _isRip(r)) {
        dropped++;
        continue;
      }
      final t = _track(r);
      if (t != null) out.add(t);
    }
    return AudiusResults(tracks: out, seen: rows.length, dropped: dropped);
  }

  Track? _track(Map<String, dynamic> j) {
    final id = '${j['id'] ?? ''}';
    if (id.isEmpty) return null;
    final user = (j['user'] as Map?)?.cast<String, dynamic>() ?? const {};
    final art = (j['artwork'] as Map?)?.cast<String, dynamic>() ?? const {};
    final permalink = '${j['permalink'] ?? ''}';
    final genre = '${j['genre'] ?? ''}';
    final mood = '${j['mood'] ?? ''}';
    return Track(
      id: '$idPrefix$id',
      name: _unescape('${j['title'] ?? ''}'),
      duration: Duration(seconds: (j['duration'] as num?)?.toInt() ?? 0),
      artistId: '${idPrefix}user:${user['id'] ?? ''}',
      artistName: _unescape('${user['name'] ?? user['handle'] ?? ''}'),
      // Audius has albums, but this shelf starts at the track: no album page
      // is opened from here yet, and an empty id says so honestly.
      albumId: '',
      albumName: genre.isEmpty ? 'AUDIUS' : genre.toUpperCase(),
      image: '${art['480x480'] ?? art['150x150'] ?? ''}',
      audio: '$_base/tracks/$id/stream?app_name=$_app',
      shareUrl: permalink.isEmpty ? 'https://audius.co' : 'https://audius.co$permalink',
      // The track page is the share link; this one points at the artist, which
      // is what the credit sheet opens for an Audius track.
      shortUrl: (user['handle'] ?? '').toString().isEmpty
          ? ''
          : 'https://audius.co/@${user['handle']}',
      // Audius' own terms: the Open Music License, with attribution.
      licenseUrl: 'https://audius.org/oml',
      position: 0,
      releaseDate: '${j['release_date'] ?? ''}',
      genres: genre.isEmpty ? const [] : [genre],
      moods: mood.isEmpty ? const [] : [mood],
      instruments: const [],
      vocal: '',
      source: Track.sourceAudius,
    );
  }

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
}
