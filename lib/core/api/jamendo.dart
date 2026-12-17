import 'package:dio/dio.dart';

import 'arabic.dart';
import 'models.dart';

/// Raised when Jamendo answers with an error envelope or the network fails.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The client id is injected at build time and never lives in source:
///   flutter run --dart-define=JAMENDO_CLIENT_ID=...
/// A web build would need a proxy instead; that is not part of phase one.
const String kJamendoClientId = String.fromEnvironment('JAMENDO_CLIENT_ID');

bool get hasApiKey => kJamendoClientId.isNotEmpty;

/// Thin client over Jamendo v3.0. Responses are memoised in memory so moving
/// between screens does not spend the monthly request allowance twice.
class Jamendo {
  Jamendo._();
  static final Jamendo instance = Jamendo._();

  static const _base = 'https://api.jamendo.com/v3.0';
  static const _include = 'musicinfo+licenses';

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 16),
  ));

  final Map<String, _Entry> _cache = {};

  /// Set from the user's quality setting at boot; the cache is cleared when it
  /// changes so an old format cannot be served from memory.
  String audioFormat = 'flac';

  void setAudioFormat(String fmt) {
    if (audioFormat == fmt) return;
    audioFormat = fmt;
    _cache.clear();
  }

  static const _ttl = Duration(minutes: 10);

  Future<List<Map<String, dynamic>>> _get(
    String path,
    Map<String, dynamic> query, {
    Duration ttl = _ttl,
    CancelToken? cancelToken,
  }) async {
    if (!hasApiKey) {
      throw ApiException('No API key in this build.');
    }
    final key = '$path?${query.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.at) < ttl) {
      return hit.rows;
    }
    try {
      final res = await _dio.get<dynamic>(
        '$_base$path',
        queryParameters: {
          'client_id': kJamendoClientId,
          'format': 'json',
          ...query,
        },
        cancelToken: cancelToken,
      );
      final body = res.data as Map<String, dynamic>;
      final headers = (body['headers'] as Map?)?.cast<String, dynamic>() ?? {};
      if ('${headers['status']}' != 'success') {
        throw ApiException(
          '${headers['error_message'] ?? 'Jamendo refused the request.'}',
        );
      }
      final rows = (body['results'] as List)
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
      _cache[key] = _Entry(DateTime.now(), rows);
      return rows;
    } on DioException catch (e) {
      throw ApiException(_networkMessage(e));
    }
  }

  String _networkMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Jamendo took too long to answer. Try again.';
      case DioExceptionType.connectionError:
        return 'No connection to Jamendo.';
      default:
        return 'Jamendo could not be reached (${e.response?.statusCode ?? 'network'}).';
    }
  }

  Future<List<Track>> tracks({
    String? tag,
    String? mood,
    String? albumId,
    String? artistId,
    String? search,
    String order = 'popularity_month',
    int limit = 30,
    int offset = 0,
  }) async {
    Map<String, dynamic> params(String term) => {
          'limit': limit,
          'offset': offset,
          // An album's tracks come back in track order; asking for any other
          // sort makes Jamendo reject the whole call.
          if (albumId == null) 'order': order,
          'include': _include,
          'audioformat': audioFormat,
          if (tag != null) 'fuzzytags': tag,
          if (mood != null) 'fuzzytags': mood,
          if (albumId != null) 'album_id': albumId,
          if (artistId != null) 'artist_id': artistId,
          if (term.isNotEmpty) 'namesearch': term,
        };

    if (search == null) {
      final rows = await _get('/tracks/', params(''));
      return rows.map(Track.fromJson).toList();
    }

    // An Arabic query is asked in every spelling that can match, and the
    // answers are merged: Jamendo indexes most Arabic artists under a Latin
    // name, so the query as typed often finds nothing on its own.
    final seen = <String>{};
    final out = <Track>[];
    for (final term in Arabic.variants(search)) {
      final rows = await _get('/tracks/', params(term));
      for (final r in rows) {
        final t = Track.fromJson(r);
        if (seen.add(t.id)) out.add(t);
      }
    }
    return out;
  }

  Future<List<Album>> albums({
    String? artistId,
    String? search,
    String? tag,
    String order = 'popularity_month',
    int limit = 24,
    int offset = 0,
  }) async {
    final rows = await _get('/albums/', {
      'limit': limit,
      'offset': offset,
      'order': order,
      'include': 'musicinfo',
      if (artistId != null) 'artist_id': artistId,
      if (search != null) 'namesearch': search,
      if (tag != null) 'fuzzytags': tag,
    });
    return rows.map(Album.fromJson).toList();
  }

  Future<List<Artist>> artists({
    String? search,
    String order = 'popularity_month',
    int limit = 24,
    int offset = 0,
  }) async {
    final rows = await _get('/artists/', {
      'limit': limit,
      'offset': offset,
      'order': order,
      if (search != null) 'namesearch': search,
    });
    return rows.map(Artist.fromJson).toList();
  }

  Future<Album?> album(String id) async {
    final rows = await _get('/albums/', {
      'limit': 1,
      'id': id,
      'include': 'musicinfo',
    });
    return rows.isEmpty ? null : Album.fromJson(rows.first);
  }

  Future<Artist?> artist(String id) async {
    final rows = await _get('/artists/', {'limit': 1, 'id': id});
    return rows.isEmpty ? null : Artist.fromJson(rows.first);
  }
}

class _Entry {
  _Entry(this.at, this.rows);
  final DateTime at;
  final List<Map<String, dynamic>> rows;
}
