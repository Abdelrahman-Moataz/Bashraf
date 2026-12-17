import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/models.dart';

/// What the app may do with the phone's own music right now.
enum DeviceAccess {
  /// Never asked. Nothing is shown, and nothing is asked for until he asks.
  unknown,
  granted,
  denied,
  blocked,
  unsupported,
}

/// The songs already on his phone, read from the system's media index.
///
/// They are referenced where they lie: the track carries the content address,
/// the player opens it directly, and nothing is copied, moved or re-encoded.
class DeviceLibrary extends ChangeNotifier {
  DeviceLibrary._();
  static final DeviceLibrary instance = DeviceLibrary._();

  static const _cacheKey = 'device_tracks_v1';
  static const _askedKey = 'device_asked_v1';

  static const _channel = MethodChannel('app.bashraf/device');

  DeviceAccess _access = DeviceAccess.unknown;
  DeviceAccess get access => _access;

  bool _scanning = false;
  bool get scanning => _scanning;

  String? _error;
  String? get error => _error;

  List<Track> _tracks = const [];
  List<Track> get tracks => List.unmodifiable(_tracks);
  bool get isEmpty => _tracks.isEmpty;

  /// Ids whose file has gone since it was indexed.
  final Set<String> _gone = <String>{};
  bool isGone(String id) => _gone.contains(id);

  /// What the phone shows him when the app asks. Said once, before it appears.
  static const promptAndroid13 =
      'Allow Bashraf to access music and audio on this device?';
  static const promptAndroid12 =
      'Allow Bashraf to access photos, media and files on your device?';

  bool get supported => !kIsWeb && Platform.isAndroid;

  /// Android 13 asks about music and audio; before that it is the shared
  /// storage permission. permission_handler maps the first to Permission.audio.
  Future<PermissionStatus> _askPermission() async {
    final audio = await Permission.audio.request();
    if (audio.isGranted) return audio;
    // Older Android reports `audio` as restricted; the storage permission is
    // the one that actually guards the media index there.
    final storage = await Permission.storage.request();
    return storage.isGranted ? storage : audio;
  }

  Future<bool> _hasPermission() async {
    if (await Permission.audio.isGranted) return true;
    return Permission.storage.isGranted;
  }

  /// The last scan, so the library is not empty while the index is read again.
  Future<void> loadCache() async {
    if (!supported) {
      _access = DeviceAccess.unsupported;
      notifyListeners();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_cacheKey);
    if (raw != null && raw.isNotEmpty) {
      _tracks = raw
          .map((e) => Track.fromJson(_decode(e)))
          .where((t) => t.id.isNotEmpty)
          .toList();
      notifyListeners();
    }
    final asked = prefs.getBool(_askedKey) ?? false;
    if (asked) {
      // Asked before: read the current answer without showing a prompt.
      try {
        final ok = await _hasPermission();
        _access = ok ? DeviceAccess.granted : DeviceAccess.denied;
        notifyListeners();
      } catch (_) {
        _access = DeviceAccess.unsupported;
        notifyListeners();
      }
    }
  }

  /// Called only from the place that offers phone music, never at launch.
  Future<bool> askAndScan() async {
    if (!supported) {
      _access = DeviceAccess.unsupported;
      notifyListeners();
      return false;
    }
    _error = null;
    try {
      final status = await _askPermission();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_askedKey, true);
      if (!status.isGranted) {
        _access = status.isPermanentlyDenied
            ? DeviceAccess.blocked
            : DeviceAccess.denied;
        notifyListeners();
        return false;
      }
      _access = DeviceAccess.granted;
      notifyListeners();
      await scan();
      return true;
    } catch (e) {
      _access = DeviceAccess.denied;
      _error = '$e';
      notifyListeners();
      return false;
    }
  }

  Future<void> openSettings() async {
    await openAppSettings();
    try {
      final ok = await _hasPermission();
      _access = ok ? DeviceAccess.granted : DeviceAccess.blocked;
      notifyListeners();
      if (ok) await scan();
    } catch (_) {
      _access = DeviceAccess.blocked;
      notifyListeners();
    }
  }

  /// Reads the media index again. Safe to call whenever the library is opened.
  Future<void> scan() async {
    if (!supported || _scanning) return;
    if (_access != DeviceAccess.granted) return;
    _scanning = true;
    notifyListeners();
    try {
      final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('songs') ??
          const <Map<Object?, Object?>>[];
      final out = <Track>[];
      for (final r in rows) {
        final uri = (r['uri'] ?? '').toString();
        if (uri.isEmpty) continue;
        out.add(Track.fromDevice(
          id: (r['id'] ?? '').toString(),
          title: (r['title'] ?? '').toString(),
          artist: (r['artist'] ?? '').toString(),
          album: (r['album'] ?? '').toString(),
          albumId: (r['albumId'] ?? '').toString(),
          duration: Duration(milliseconds: int.tryParse('${r['duration']}') ?? 0),
          uri: uri,
          position: out.length + 1,
        ));
      }
      _tracks = out;
      _gone.clear();
      _error = null;
      await _writeCache();
    } catch (e) {
      _error = '$e';
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  /// True when the address still resolves. A song removed from the phone, or
  /// left on an SD card that is no longer mounted, fails here.
  Future<bool> stillThere(Track t) async {
    if (!t.isDevice) return true;
    try {
      final uri = Uri.parse(t.audio);
      if (uri.scheme == 'file') {
        final f = File(uri.toFilePath());
        return await f.exists();
      }
      // A content address: ask the media index for that row.
      final id = t.id.split(':').last;
      if (id.isEmpty) return true;
      final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('songs') ??
          const <Map<Object?, Object?>>[];
      return rows.any((r) => (r['id'] ?? '').toString() == id);
    } catch (_) {
      return true;
    }
  }

  /// Used by the preview entry point to draw the section without a phone.
  /// Nothing in the app calls it.
  void debugSeed(List<Track> list, {DeviceAccess access = DeviceAccess.granted}) {
    _tracks = list;
    _access = access;
    notifyListeners();
  }

  void markGone(Track t) {
    if (_gone.add(t.id)) notifyListeners();
  }

  Future<void> forget() async {
    _tracks = const [];
    _gone.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    notifyListeners();
  }

  Future<void> _writeCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _cacheKey,
      _tracks.map((t) => _encode(t.toJson())).toList(),
    );
  }

  static String _encode(Map<String, dynamic> m) => m.entries
      .map((e) => '${e.key}\u0001${e.value is List ? (e.value as List).join('\u0002') : e.value}')
      .join('\u0003');

  static Map<String, dynamic> _decode(String s) {
    final out = <String, dynamic>{};
    for (final pair in s.split('\u0003')) {
      final i = pair.indexOf('\u0001');
      if (i <= 0) continue;
      final k = pair.substring(0, i);
      final v = pair.substring(i + 1);
      if (k == 'duration') {
        out[k] = int.tryParse(v) ?? 0;
      } else if (k == 'position') {
        out[k] = int.tryParse(v) ?? 0;
      } else if (k == 'genres' || k == 'moods' || k == 'instruments') {
        out[k] = v.isEmpty ? <String>[] : v.split('\u0002');
      } else {
        out[k] = v;
      }
    }
    return out;
  }
}
