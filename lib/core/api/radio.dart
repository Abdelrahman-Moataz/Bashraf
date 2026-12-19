import 'package:dio/dio.dart';

import 'models.dart';

/// One live station from the Radio Browser directory.
class Station {
  const Station({
    required this.uuid,
    required this.name,
    required this.url,
    required this.country,
    required this.language,
    required this.tags,
    required this.bitrate,
    required this.codec,
    required this.favicon,
    required this.clicks,
    required this.votes,
  });

  final String uuid;
  final String name;
  final String url;
  final String country;
  final String language;
  final String tags;
  final int bitrate;
  final String codec;
  final String favicon;
  final int clicks;
  final int votes;

  /// A station is played, never kept: it has no length and no file.
  Track asTrack() => Track(
        id: 'radio:$uuid',
        name: name,
        duration: Duration.zero,
        artistId: '',
        artistName: country.isEmpty ? 'Live radio' : country,
        albumId: '',
        albumName: '',
        image: favicon,
        audio: url,
        shareUrl: '',
        shortUrl: '',
        licenseUrl: '',
        position: 0,
        releaseDate: '',
        genres: const [],
        moods: const [],
        instruments: const [],
        vocal: '',
        source: Track.sourceRadio,
        streamLabel: [
          if (bitrate > 0) '$bitrate kbps',
          if (codec.isNotEmpty) codec,
        ].join(' '),
      );
}

/// Radio Browser: a public, crowd-maintained directory of live streams.
///
/// The directory's data is public domain (CC0) and the service asks three
/// things of a client: find it through its DNS name rather than a hard-coded
/// mirror, say who you are in a user agent, and report a click when someone
/// listens. All three are done here. The audio itself is the station's own
/// stream: Bashraf never records or caches it.
class RadioBrowser {
  RadioBrowser._() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'User-Agent': userAgent},
    ));
  }

  static final RadioBrowser instance = RadioBrowser._();
  late final Dio _dio;

  /// Discovery by DNS name: this resolves to whichever mirrors are alive.
  static const _base = 'https://all.api.radio-browser.info';
  static const userAgent = 'Bashraf/1.10 (+https://github.com/Abdelrahman-Moataz/Bashraf)';

  static const countries = <String, String>{
    '': 'All Arabic',
    'EG': 'Egypt',
    'LB': 'Lebanon',
    'SA': 'Saudi Arabia',
    'AE': 'UAE',
    'MA': 'Morocco',
    'TN': 'Tunisia',
    'DZ': 'Algeria',
    'JO': 'Jordan',
    'IQ': 'Iraq',
    'SY': 'Syria',
    'KW': 'Kuwait',
    'QA': 'Qatar',
  };

  /// Arabic-language stations, most listened to first. Broken streams are
  /// filtered by the directory itself, not by us.
  Future<List<Station>> arabic({String country = '', int limit = 60}) async {
    final res = await _dio.get<List<dynamic>>(
      '$_base/json/stations/search',
      queryParameters: {
        'language': 'arabic',
        'hidebroken': 'true',
        'order': 'clickcount',
        'reverse': 'true',
        'limit': '$limit',
        if (country.isNotEmpty) 'countrycode': country,
      },
    );
    return ((res.data) ?? const [])
        .whereType<Map>()
        .map((e) => _station(e.cast<String, dynamic>()))
        .where((s) => s.url.isNotEmpty)
        .toList();
  }

  /// Tells the directory a station was played. Best effort: a listener never
  /// waits for it, and a failure changes nothing.
  Future<void> reportPlay(Station s) async {
    try {
      await _dio.get('$_base/json/url/${s.uuid}');
    } catch (_) {
      // Nothing to do: this is a courtesy to the directory.
    }
  }

  Station _station(Map<String, dynamic> j) => Station(
        uuid: '${j['stationuuid'] ?? ''}',
        name: _clean('${j['name'] ?? ''}'),
        url: '${j['url_resolved'] ?? j['url'] ?? ''}',
        country: '${j['country'] ?? ''}',
        language: '${j['language'] ?? ''}',
        tags: _clean('${j['tags'] ?? ''}'),
        bitrate: int.tryParse('${j['bitrate'] ?? 0}') ?? 0,
        codec: '${j['codec'] ?? ''}',
        favicon: '${j['favicon'] ?? ''}',
        clicks: int.tryParse('${j['clickcount'] ?? 0}') ?? 0,
        votes: int.tryParse('${j['votes'] ?? 0}') ?? 0,
      );

  static String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();
}
