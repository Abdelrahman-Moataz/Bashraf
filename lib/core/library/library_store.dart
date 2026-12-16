import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/models.dart';

/// One line of listening history.
class RecentEntry {
  const RecentEntry({required this.track, required this.at, this.position});

  final Track track;
  final DateTime at;
  final Duration? position;

  Map<String, dynamic> toJson() => {
        'track': track.toJson(),
        'at': at.millisecondsSinceEpoch,
        if (position != null) 'position': position!.inSeconds,
      };

  factory RecentEntry.fromJson(Map<String, dynamic> j) => RecentEntry(
        track: Track.fromJson((j['track'] as Map).cast<String, dynamic>()),
        at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt()),
        position: j['position'] == null
            ? null
            : Duration(seconds: (j['position'] as num).toInt()),
      );
}

/// A list he made. On the device, no account, no server.
class Playlist {
  Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.tracks,
  });

  final String id;
  String name;
  final DateTime createdAt;
  final List<Track> tracks;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'created_at': createdAt.millisecondsSinceEpoch,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };

  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(
        id: j['id'] as String,
        name: j['name'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch((j['created_at'] as num).toInt()),
        tracks: (j['tracks'] as List? ?? const [])
            .map((e) => Track.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

/// Where he stopped.
class ResumeState {
  const ResumeState({
    required this.queue,
    required this.index,
    required this.position,
  });

  final List<Track> queue;
  final int index;
  final Duration position;

  Track? get track => (index >= 0 && index < queue.length) ? queue[index] : null;

  Map<String, dynamic> toJson() => {
        'queue': queue.map((t) => t.toJson()).toList(),
        'index': index,
        'position': position.inSeconds,
      };

  factory ResumeState.fromJson(Map<String, dynamic> j) => ResumeState(
        queue: (j['queue'] as List? ?? const [])
            .map((e) => Track.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        index: (j['index'] as num?)?.toInt() ?? 0,
        position: Duration(seconds: (j['position'] as num?)?.toInt() ?? 0),
      );
}

/// The library that lives on the device: what he liked, what he listened to,
/// the lists he made, and the place he stopped. One JSON document in the app's
/// own preferences, written through a short debounce so a scrubbing finger
/// does not hammer the disk.
class Library extends ChangeNotifier {
  static const _key = 'bashraf.library.v1';

  final List<Track> _liked = [];
  final List<RecentEntry> _recent = [];
  final List<Playlist> _playlists = [];
  ResumeState? _resume;

  bool _ready = false;
  Timer? _saveTimer;

  bool get ready => _ready;
  List<Track> get liked => List.unmodifiable(_liked);
  List<RecentEntry> get recent => List.unmodifiable(_recent);
  List<Playlist> get playlists => List.unmodifiable(_playlists);
  ResumeState? get resume => _resume;

  bool isLiked(String trackId) => _liked.any((t) => t.id == trackId);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final map = (jsonDecode(raw) as Map).cast<String, dynamic>();
        for (final e in (map['liked'] as List? ?? const [])) {
          _liked.add(Track.fromJson((e as Map).cast<String, dynamic>()));
        }
        for (final e in (map['recent'] as List? ?? const [])) {
          _recent.add(RecentEntry.fromJson((e as Map).cast<String, dynamic>()));
        }
        for (final e in (map['playlists'] as List? ?? const [])) {
          _playlists.add(Playlist.fromJson((e as Map).cast<String, dynamic>()));
        }
        final r = map['resume'];
        if (r is Map) _resume = ResumeState.fromJson(r.cast<String, dynamic>());
      }
    } catch (_) {
      // A damaged file must not stop the app opening. Start clean instead.
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> toggleLike(Track t) async {
    final at = _liked.indexWhere((e) => e.id == t.id);
    if (at >= 0) {
      _liked.removeAt(at);
    } else {
      _liked.insert(0, t);
    }
    notifyListeners();
    _scheduleSave();
  }

  /// Newest first, one entry per track.
  void recordPlay(Track t) {
    _recent.removeWhere((e) => e.track.id == t.id);
    _recent.insert(0, RecentEntry(track: t, at: DateTime.now()));
    if (_recent.length > 80) _recent.removeRange(80, _recent.length);
    notifyListeners();
    _scheduleSave();
  }

  void setResume(List<Track> queue, int index, Duration position) {
    if (queue.isEmpty || index < 0 || index >= queue.length) return;
    // Only the tracks around the current one: enough to carry on, small enough
    // to write every few seconds.
    final from = (index - 6).clamp(0, queue.length);
    final to = (index + 14).clamp(0, queue.length);
    final slice = queue.sublist(from, to);
    _resume = ResumeState(queue: slice, index: index - from, position: position);
    _scheduleSave();
  }

  void clearResume() {
    _resume = null;
    notifyListeners();
    _scheduleSave();
  }

  Playlist createPlaylist(String name) {
    final p = Playlist(
      id: 'pl-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Untitled list' : name.trim(),
      createdAt: DateTime.now(),
      tracks: [],
    );
    _playlists.add(p);
    notifyListeners();
    _scheduleSave();
    return p;
  }

  void addToPlaylist(String playlistId, Track t) {
    final at = _playlists.indexWhere((e) => e.id == playlistId);
    if (at < 0) return;
    if (_playlists[at].tracks.any((e) => e.id == t.id)) return;
    _playlists[at].tracks.add(t);
    notifyListeners();
    _scheduleSave();
  }

  void removeFromPlaylist(String playlistId, String trackId) {
    final at = _playlists.indexWhere((e) => e.id == playlistId);
    if (at < 0) return;
    _playlists[at].tracks.removeWhere((e) => e.id == trackId);
    notifyListeners();
    _scheduleSave();
  }

  void renamePlaylist(String playlistId, String name) {
    final at = _playlists.indexWhere((e) => e.id == playlistId);
    if (at < 0) return;
    _playlists[at].name =
        name.trim().isEmpty ? _playlists[at].name : name.trim();
    notifyListeners();
    _scheduleSave();
  }

  void deletePlaylist(String playlistId) {
    _playlists.removeWhere((e) => e.id == playlistId);
    notifyListeners();
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 700), _save);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'liked': _liked.map((t) => t.toJson()).toList(),
          'recent': _recent.map((e) => e.toJson()).toList(),
          'playlists': _playlists.map((e) => e.toJson()).toList(),
          if (_resume != null) 'resume': _resume!.toJson(),
        }),
      );
    } catch (_) {
      // If the write fails the app keeps working; the next change retries.
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _save();
    super.dispose();
  }
}

/// Makes the library reachable anywhere, the same way the player is.
class LibraryScope extends InheritedNotifier<Library> {
  const LibraryScope({super.key, required Library library, required super.child})
      : super(notifier: library);

  static Library of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LibraryScope>();
    assert(scope != null, 'LibraryScope is missing above this widget');
    return scope!.notifier!;
  }

  static Library read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<LibraryScope>();
    return scope!.notifier!;
  }
}
