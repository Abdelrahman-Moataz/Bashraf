import 'package:dio/dio.dart';

import 'arabic.dart';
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

class AudiusArtist {
  const AudiusArtist({
    required this.id,
    required this.name,
    required this.handle,
    required this.trackCount,
    required this.followers,
    required this.bio,
    required this.picture,
  });

  final String id;
  final String name;
  final String handle;
  final int trackCount;
  final int followers;
  final String bio;
  final String picture;

  String art([int px = 600]) {
    if (picture.isEmpty) return '';
    return picture.replaceAll(RegExp(r'\\d+x\\d+'), '${px}x$px');
  }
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
  /// 'audius:user:ePxqm' back to 'ePxqm', the id the API takes.
  static String bareUserId(String artistId) =>
      artistId.replaceFirst('${idPrefix}user:', '');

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

    // An Arabic query is asked in every spelling worth asking: as typed, with
    // the letters folded, and under the Latin name the catalogue uses.
    final variants = Arabic.variants(query);
    final seenIds = <String>{};
    final out = <Track>[];
    var dropped = 0;
    var seen = 0;
    for (final v in variants) {
      final res = await _dio.get<Map<String, dynamic>>(
        '$_base/tracks/search',
        queryParameters: {'query': v, 'app_name': _app, 'limit': limit},
      );
      final rows = ((res.data?['data'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
      seen += rows.length;
      for (final r in rows) {
        if (!_playable(r) || _isRip(r)) {
          dropped++;
          continue;
        }
        final t = _track(r);
        if (t != null && seenIds.add(t.id)) out.add(t);
      }
    }
    // An Arabic query answers in Arabic: a Latin-title track that the
    // catalogue matched by fuzzy spelling is not what he asked for.
    final filtered = Arabic.hasArabic(query)
        ? out.where((t) => Arabic.hasArabic('${t.name} ${t.artistName}')).toList()
        : out;
    return AudiusResults(tracks: filtered, seen: seen, dropped: dropped);
  }

  /// One artist, by the id this client hands out (without the prefix).
  Future<AudiusArtist?> artist(String id) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$_base/users/$id',
      queryParameters: {'app_name': _app},
    );
    final data = res.data?['data'];
    if (data is! Map) return null;
    return _artist(data.cast<String, dynamic>());
  }

  /// Everything that artist has published, newest first as Audius orders it.
  Future<List<Track>> artistTracks(String id, {int limit = 40}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$_base/users/$id/tracks',
      queryParameters: {'app_name': _app, 'limit': limit},
    );
    final rows = ((res.data?['data'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final out = <Track>[];
    for (final r in rows) {
      if (!_playable(r) || _isRip(r)) continue;
      final t = _track(r);
      if (t != null) out.add(t);
    }
    return out;
  }

  /// Artists matching a query. This is what makes the Arabic side browsable:
  /// Audius has no Arabic genre, so artists are the way in.
  Future<List<AudiusArtist>> searchArtists(String query, {int limit = 8}) async {
    final q = normalise(query);
    if (q.isEmpty) return const [];
    final res = await _dio.get<Map<String, dynamic>>(
      '$_base/users/search',
      queryParameters: {'query': q, 'app_name': _app, 'limit': limit},
    );
    return ((res.data?['data'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => _artist(e.cast<String, dynamic>()))
        .toList();
  }

  /// Artists that actually come up when people play this word.
  ///
  /// Searching users directly surfaces pages that are named after a word but
  /// have nothing in them; the artists behind real tracks are the honest
  /// answer to "who is on this shelf".
  Future<List<AudiusArtist>> artistsFromTracks(String query, {int limit = 20}) async {
    final q = normalise(query);
    if (q.isEmpty) return const [];
    final res = await _dio.get<Map<String, dynamic>>(
      '$_base/tracks/search',
      queryParameters: {'query': q, 'app_name': _app, 'limit': limit},
    );
    final rows = ((res.data?['data'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final seen = <String>{};
    final out = <AudiusArtist>[];
    for (final r in rows) {
      if (!_playable(r) || _isRip(r)) continue;
      final u = (r['user'] as Map?)?.cast<String, dynamic>();
      if (u == null) continue;
      final a = _artist(u);
      if (a.id.isEmpty) continue;
      if (seen.add(a.id)) out.add(a);
    }
    return out;
  }

  AudiusArtist _artist(Map<String, dynamic> j) {
    final pic = (j['profile_picture'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AudiusArtist(
      id: '${j['id'] ?? ''}',
      name: _unescape('${j['name'] ?? j['handle'] ?? ''}'),
      handle: '${j['handle'] ?? ''}',
      trackCount: (j['track_count'] as num?)?.toInt() ?? 0,
      followers: (j['follower_count'] as num?)?.toInt() ?? 0,
      bio: '${j['bio'] ?? ''}'.trim(),
      picture: '${pic['480x480'] ?? pic['150x150'] ?? ''}',
    );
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
