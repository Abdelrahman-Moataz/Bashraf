import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/models.dart';
import 'local_files.dart';

/// Where a track stands with respect to the device.
enum DownloadStatus { none, queued, running, done, failed }

class DownloadState {
  const DownloadState({
    required this.status,
    this.received = 0,
    this.total = 0,
    this.path,
    this.quality,
    this.error,
  });

  final DownloadStatus status;
  final int received;
  final int total;
  final String? path;
  final String? quality;
  final String? error;

  double get fraction => total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;

  DownloadState copyWith({
    DownloadStatus? status,
    int? received,
    int? total,
    String? path,
    String? quality,
    String? error,
  }) =>
      DownloadState(
        status: status ?? this.status,
        received: received ?? this.received,
        total: total ?? this.total,
        path: path ?? this.path,
        quality: quality ?? this.quality,
        error: error ?? this.error,
      );

  Map<String, dynamic> toJson() => {
        'path': path,
        'quality': quality,
        'bytes': total,
      };
}

/// Files he asked to keep, on the device, playable with the network off.
///
/// The directory is injected so this can be exercised in a test against a
/// temporary folder rather than the real app storage.
class DownloadStore extends ChangeNotifier {
  DownloadStore({
    LocalFiles? files,
    Dio? dio,
    Future<SharedPreferences> Function()? prefs,
  })  : _files = files ?? LocalFiles(),
        _dio = dio ?? Dio(),
        _prefs = prefs ?? SharedPreferences.getInstance;

  static const _key = 'bashraf.downloads.v1';

  final LocalFiles _files;
  final Dio _dio;
  final Future<SharedPreferences> Function() _prefs;

  final Map<String, DownloadState> _states = {};
  final Map<String, String> _titles = {};
  final Map<String, Track> _tracks = {};
  CancelToken? _bulkCancel;

  DownloadState stateOf(String trackId) =>
      _states[trackId] ?? const DownloadState(status: DownloadStatus.none);

  bool isOnDevice(String trackId) =>
      stateOf(trackId).status == DownloadStatus.done;

  String? localPath(String trackId) {
    final s = stateOf(trackId);
    return s.status == DownloadStatus.done ? s.path : null;
  }

  int get count => _states.values.where((s) => s.status == DownloadStatus.done).length;

  /// Ids on the device, newest first, with the title kept for the list.
  List<String> get onDevice => _states.entries
      .where((e) => e.value.status == DownloadStatus.done)
      .map((e) => e.key)
      .toList();

  String? titleOf(String trackId) => _titles[trackId];

  /// The tracks themselves, so the device list plays with no network.
  List<Track> get tracksOnDevice => _states.entries
      .where((e) => e.value.status == DownloadStatus.done)
      .map((e) => _tracks[e.key])
      .whereType<Track>()
      .toList();

  Future<void> load() async {
    try {
      final p = await _prefs();
      final raw = p.getString(_key);
      if (raw == null || raw.isEmpty) return;
      final map = (jsonDecode(raw) as Map).cast<String, dynamic>();
      for (final e in map.entries) {
        final v = (e.value as Map).cast<String, dynamic>();
        final path = v['path'] as String?;
        if (path == null) continue;
        if (!await _files.exists(path)) continue;
        _states[e.key] = DownloadState(
          status: DownloadStatus.done,
          path: path,
          quality: v['quality'] as String?,
          total: (v['bytes'] as num?)?.toInt() ?? 0,
        );
        _titles[e.key] = (v['title'] as String?) ?? '';
        final t = v['track'];
        if (t is Map) {
          _tracks[e.key] = Track.fromJson(t.cast<String, dynamic>());
        }
      }
      notifyListeners();
    } catch (_) {
      // A damaged index must not stop the app opening.
    }
  }

  Future<void> download(Track track, {bool lossless = true}) async {
    if (stateOf(track.id).status == DownloadStatus.running) return;
    final url = lossless ? track.audio : (track.fallbackAudio ?? track.audio);
    final quality = lossless && track.isLossless ? 'FLAC' : 'MP3 128';
    final ext = quality == 'FLAC' ? 'flac' : 'mp3';

    _states[track.id] = DownloadState(
      status: DownloadStatus.running,
      quality: quality,
    );
    _titles[track.id] = track.name;
    _tracks[track.id] = track;
    notifyListeners();

    String? target;
    String? part;
    try {
      target = await _files.downloadsPath('${track.id}.$ext');
      part = '$target.part';

      await _dio.download(
        url,
        part,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          _states[track.id] = DownloadState(
            status: DownloadStatus.running,
            received: received,
            total: total,
            quality: quality,
          );
          notifyListeners();
        },
      );
      // Only a complete file gets the real name, so a half download can never
      // be mistaken for one he can play on a plane.
      await _files.move(part, target);
      final size = await _files.size(target);
      _states[track.id] = DownloadState(
        status: DownloadStatus.done,
        received: size,
        total: size,
        path: target,
        quality: quality,
      );
      await _save();
    } catch (e) {
      try {
        if (part != null) await _files.delete(part);
      } catch (_) {}
      _states[track.id] = DownloadState(
        status: DownloadStatus.failed,
        error: '$e',
        quality: quality,
      );
    }
    notifyListeners();
  }

  Future<void> remove(String trackId) async {
    final s = stateOf(trackId);
    final path = s.path;
    _states.remove(trackId);
    _titles.remove(trackId);
    _tracks.remove(trackId);
    notifyListeners();
    if (path != null) {
      try {
        await _files.delete(path);
      } catch (_) {}
    }
    await _save();
  }

  void cancelAll() {
    _bulkCancel?.cancel('cancelled');
    _bulkCancel = null;
  }

  Future<void> _save() async {
    try {
      final p = await _prefs();
      final out = <String, dynamic>{};
      for (final e in _states.entries) {
        if (e.value.status != DownloadStatus.done) continue;
        out[e.key] = {
          ...e.value.toJson(),
          'title': _titles[e.key] ?? '',
          if (_tracks[e.key] != null) 'track': _tracks[e.key]!.toJson(),
        };
      }
      await p.setString(_key, jsonEncode(out));
    } catch (_) {}
  }
}
