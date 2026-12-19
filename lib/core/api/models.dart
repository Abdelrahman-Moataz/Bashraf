/// Jamendo payloads, narrowed to what the app actually uses.
class Track {
  static const sourceJamendo = 'jamendo';
  static const sourceAudius = 'audius';
  static const sourceDevice = 'device';
  static const sourceRadio = 'radio';

  const Track({
    required this.id,
    required this.name,
    required this.duration,
    required this.artistId,
    required this.artistName,
    required this.albumId,
    required this.albumName,
    required this.image,
    required this.audio,
    required this.shareUrl,
    required this.shortUrl,
    required this.licenseUrl,
    required this.position,
    required this.releaseDate,
    required this.genres,
    required this.moods,
    required this.instruments,
    required this.vocal,
    this.source = sourceJamendo,
    this.streamLabel = '',
  });

  final String id;
  final String name;
  final Duration duration;
  final String artistId;
  final String artistName;
  final String albumId;
  final String albumName;
  final String image;
  final String audio;
  final String shareUrl;
  final String shortUrl;
  final String licenseUrl;
  final int position;
  final String releaseDate;
  final List<String> genres;
  final List<String> moods;
  final List<String> instruments;
  final String vocal;

  /// Which shelf this came from. Ids are namespaced by it, so a like, a list
  /// entry and a downloaded file can never collide across the two catalogues.
  final String source;

  /// For a live stream: its real bitrate and codec, in the words people use.
  /// A station is never "MP3 128" unless that is what it sends.
  final String streamLabel;

  bool get isAudius => source == sourceAudius;

  /// A song that lives on his phone. It is played where it lies: the audio
  /// field is a content:// address, never a copy and never a re-encode.
  bool get isDevice => source == sourceDevice;

  /// A live stream. It has no length, no file and no credit line to keep:
  /// it is played as it arrives and never recorded.
  bool get isRadio => source == sourceRadio;

  /// Built from one row of the phone's own media index.
  factory Track.fromDevice({
    required String id,
    required String title,
    required String artist,
    required String album,
    required Duration duration,
    required String uri,
    String albumId = '',
    int position = 0,
  }) =>
      Track(
        id: 'device:$id',
        name: title.isEmpty ? 'Untitled' : title,
        duration: duration,
        artistId: 'device-artist:$artist',
        artistName: artist.isEmpty ? 'Unknown artist' : artist,
        albumId: albumId.isEmpty ? '' : 'device-album:$albumId',
        albumName: album.isEmpty ? '' : album,
        image: '',
        audio: uri,
        shareUrl: '',
        shortUrl: '',
        licenseUrl: '',
        position: position,
        releaseDate: '',
        genres: const [],
        moods: const [],
        instruments: const [],
        vocal: '',
        source: sourceDevice,
      );

  factory Track.fromJson(Map<String, dynamic> j) {
    final mi = (j['musicinfo'] as Map?)?.cast<String, dynamic>() ?? const {};
    final tags = (mi['tags'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<String> list(Object? v) =>
        (v as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    return Track(
      id: '${j['id']}',
      name: _text(j['name']),
      duration: Duration(seconds: int.tryParse('${j['duration']}') ?? 0),
      artistId: '${j['artist_id']}',
      artistName: _text(j['artist_name']),
      albumId: '${j['album_id']}',
      albumName: _text(j['album_name']),
      image: (j['album_image'] ?? j['image'] ?? '').toString(),
      audio: (j['audio'] ?? '').toString(),
      shareUrl: (j['shareurl'] ?? '').toString(),
      shortUrl: (j['shorturl'] ?? '').toString(),
      licenseUrl: (j['license_ccurl'] ?? '').toString(),
      position: int.tryParse('${j['position']}') ?? 0,
      releaseDate: (j['releasedate'] ?? '').toString(),
      genres: list(tags['genres']),
      moods: list(tags['vartags']),
      instruments: list(tags['instruments']),
      vocal: (mi['vocalinstrumental'] ?? '').toString(),
      source: (j['source'] ?? sourceJamendo).toString(),
      streamLabel: '${j['stream_label'] ?? ''}',
    );
  }

  /// Covers come back at 300px by default; ask for the size we draw.
  String art([int px = 600]) => _resize(image, px);

  /// The catalogue serves the track in more than one format. We ask for the
  /// best one it has; this says which that is, in the words people use.
  bool get isLossless => audio.contains('format=flac');

  String get qualityLabel => isRadio
      ? (streamLabel.isEmpty ? 'LIVE' : streamLabel)
      : (isLossless ? 'FLAC' : 'MP3 128');

  /// The same track in the guaranteed format, for when the good one is missing.
  String? get fallbackAudio {
    if (!isLossless) return null;
    return audio.replaceAll('format=flac', 'format=mp32');
  }

  /// A copy carrying a different row number, for lists that number their own
  /// rows (an artist page, for instance) rather than the catalogue's order.
  Track numbered(int position) => Track(
        id: id,
        name: name,
        duration: duration,
        artistId: artistId,
        artistName: artistName,
        albumId: albumId,
        albumName: albumName,
        image: image,
        audio: audio,
        shareUrl: shareUrl,
        shortUrl: shortUrl,
        licenseUrl: licenseUrl,
        position: position,
        releaseDate: releaseDate,
        genres: genres,
        moods: moods,
        instruments: instruments,
        vocal: vocal,
        source: source,
      );

  /// Written to the device's library file, so a track saved today still opens
  /// tomorrow with no network.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'duration': duration.inSeconds,
        'artist_id': artistId,
        'artist_name': artistName,
        'album_id': albumId,
        'album_name': albumName,
        'album_image': image,
        'audio': audio,
        'shareurl': shareUrl,
        'shorturl': shortUrl,
        'license_ccurl': licenseUrl,
        'position': position,
        'releasedate': releaseDate,
        'genres': genres,
        'moods': moods,
        'instruments': instruments,
        'vocal': vocal,
        'source': source,
        if (streamLabel.isNotEmpty) 'stream_label': streamLabel,
      };
}

class Album {
  const Album({
    required this.id,
    required this.name,
    required this.artistId,
    required this.artistName,
    required this.image,
    required this.shareUrl,
    required this.releaseDate,
  });

  final String id;
  final String name;
  final String artistId;
  final String artistName;
  final String image;
  final String shareUrl;
  final String releaseDate;

  factory Album.fromJson(Map<String, dynamic> j) => Album(
        id: '${j['id']}',
        name: _text(j['name']),
        artistId: '${j['artist_id']}',
        artistName: _text(j['artist_name']),
        image: (j['image'] ?? '').toString(),
        shareUrl: (j['shareurl'] ?? '').toString(),
        releaseDate: (j['releasedate'] ?? '').toString(),
      );

  String art([int px = 600]) => _resize(image, px);

  String get year => releaseDate.length >= 4 ? releaseDate.substring(0, 4) : '';
}

class Artist {
  const Artist({
    required this.id,
    required this.name,
    required this.image,
    required this.shareUrl,
    required this.website,
  });

  final String id;
  final String name;
  final String image;
  final String shareUrl;
  final String website;

  factory Artist.fromJson(Map<String, dynamic> j) => Artist(
        id: '${j['id']}',
        name: _text(j['name']),
        image: (j['image'] ?? '').toString(),
        shareUrl: (j['shareurl'] ?? '').toString(),
        website: (j['website'] ?? '').toString(),
      );

  String art([int px = 600]) => _resize(image, px);
}

/// A browse tile: a Jamendo tag with the label the app shows.
class Tag {
  const Tag(this.value, this.label);
  final String value;
  final String label;
}

/// Jamendo returns some names HTML-escaped ("Bessonn&amp;sa"). Clean them so
/// the interface never shows an entity.
String _text(Object? v) {
  var out = (v ?? '').toString();
  if (!out.contains('&')) return out;
  const map = {
    '&amp;': '&',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
  };
  map.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

String _resize(String url, int px) {
  if (url.isEmpty) return url;
  // Jamendo's image host only serves a few sizes; asking for anything smaller
  // than 300 comes back as an error, so 300 is the floor.
  final size = px < 300 ? 300 : px;
  var out = url.replaceAll('width=300', 'width=$size');
  out = out.replaceAll('height=300', 'height=$size');
  return out;
}
