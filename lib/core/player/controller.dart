import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';

import '../api/jamendo.dart';
import '../api/models.dart';
import '../art/palette.dart';
import '../device/device_library.dart';
import '../downloads/downloads.dart';
import '../library/library_store.dart';
import '../notifications.dart';
import '../settings.dart';
import 'handler.dart';

/// The single place the UI reads playback from.
class PlayerController extends ChangeNotifier {
  PlayerController(
    this.handler,
    this.library,
    this.downloads,
    this.settings,
    this.notifications,
  ) {
    _subs.add(handler.player.playerStateStream.listen((_) => notifyListeners()));
    _subs.add(handler.player.currentIndexStream.listen((_) {
      _loadPalette();
      final t = current;
      // A station is not a track: it never enters his history.
      if (t != null && !_restoring && !t.isRadio) library.recordPlay(t);
      notifyListeners();
    }));
    // Remember the place, a few times a minute rather than every frame.
    _subs.add(handler.player.positionStream.listen(_maybeRemember));
  }

  final BashrafHandler handler;
  final Library library;
  final DownloadStore downloads;
  final Settings settings;
  final Notifications notifications;

  bool _restoring = false;
  DateTime _lastRemember = DateTime.fromMillisecondsSinceEpoch(0);
  final List<StreamSubscription<dynamic>> _subs = [];

  ArtPalette palette = ArtPalette.fallback;

  AudioPlayer get player => handler.player;
  Track? get current => handler.current;
  List<Track> get queue => handler.tracks;
  int get index => handler.index;
  bool get playing => handler.player.playing;
  bool get hasTrack => current != null;

  /// FLAC, MP3 128: whatever is actually streaming.
  String get quality => handler.quality;

  /// Why a live stream stopped, if it did.
  String? get streamError => handler.streamError;

  /// Asks the station for its stream again.
  Future<void> retryStream() async {
    await handler.retryStream();
    notifyListeners();
  }

  Duration get duration =>
      handler.player.duration ?? current?.duration ?? Duration.zero;

  Stream<Duration> get positionStream => handler.player.positionStream;

  /// Replaces the queue and starts playing at [start].
  Future<void> play(List<Track> list, int start) async {
    // The first track is the first moment the notification permission matters.
    unawaited(notifications.ensureAsked());

    // A song that has left the phone is dropped from the queue rather than
    // failing halfway through it.
    var queue = list;
    var at = start;
    if (list.any((t) => t.isDevice)) {
      final device = DeviceLibrary.instance;
      final target = (start >= 0 && start < list.length) ? list[start] : null;
      queue = list.where((t) => !(t.isDevice && device.isGone(t.id))).toList();
      if (target != null) {
        at = queue.indexWhere((t) => t.id == target.id);
        if (at < 0) {
          // The song he pressed is the one that is gone.
          device.markGone(target);
          notifyListeners();
          return;
        }
      }
      if (queue.isEmpty) return;
    }

    try {
      await handler.start(queue, at);
    } catch (_) {
      final current = (at >= 0 && at < queue.length) ? queue[at] : null;
      if (current != null && current.isDevice) {
        DeviceLibrary.instance.markGone(current);
      }
      notifyListeners();
      return;
    }
    notifyListeners();
  }

  Future<void> toggle() async {
    if (!handler.player.playing) unawaited(notifications.ensureAsked());
    if (handler.player.playing) {
      await handler.player.pause();
    } else {
      if (handler.player.processingState == ProcessingState.completed) {
        await handler.player.seek(Duration.zero);
      }
      await handler.player.play();
    }
    notifyListeners();
  }

  Future<void> next() async {
    await handler.skipToNext();
    notifyListeners();
  }

  Future<void> previous() async {
    await handler.skipToPrevious();
    notifyListeners();
  }

  Future<void> jumpTo(int i) async {
    await handler.skipToQueueItem(i);
    notifyListeners();
  }

  /// Moves a track within the queue. The playing track keeps playing; only
  /// the running order changes.
  /// Keeps a track on the device, in the quality the setting asks for.
  Future<void> downloadTrack(Track t) async {
    await downloads.download(t, lossless: settings.lossless);
    notifyListeners();
  }

  Future<void> removeDownload(Track t) async {
    await downloads.remove(t.id);
    notifyListeners();
  }

  Future<void> setQuality(AudioQuality q) async {
    await settings.setQuality(q);
    handler.downloads = downloads;
    // The next request asks for the new format.
    Jamendo.instance.setAudioFormat(settings.audioFormat);
    notifyListeners();
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    await handler.move(oldIndex, newIndex);
    notifyListeners();
  }

  Future<void> seekFraction(double f) async {
    final d = duration;
    if (d.inMilliseconds <= 0) return;
    await handler.seek(Duration(milliseconds: (d.inMilliseconds * f).round()));
  }

  void _maybeRemember(Duration pos) {
    final t = current;
    // A live stream has no place to come back to, and saving it would throw
    // away the track he was actually resuming.
    if (t == null || _restoring || t.isRadio) return;
    final now = DateTime.now();
    if (now.difference(_lastRemember).inSeconds < 4) return;
    _lastRemember = now;
    library.setResume(queue, index, pos);
  }

  /// Picks up where he stopped: the queue is back, paused at the same second.
  Future<void> restore(ResumeState state) async {
    _restoring = true;
    try {
      await handler.restore(state.queue, state.index, state.position);
      await _loadPalette();
    } finally {
      _restoring = false;
    }
    notifyListeners();
  }

  Future<void> _loadPalette() async {
    final t = current;
    if (t == null) {
      palette = ArtPalette.fallback;
      return;
    }
    final cached = ArtPalette.cached(t.art(600));
    if (cached != null) {
      palette = cached;
      notifyListeners();
      return;
    }
    palette = ArtPalette.fallback;
    final fresh = await ArtPalette.of(t.art(600));
    if (handler.current?.id == t.id) {
      palette = fresh;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

/// Makes the player reachable from anywhere without a package.
class PlayerScope extends InheritedNotifier<PlayerController> {
  const PlayerScope({
    super.key,
    required PlayerController controller,
    required super.child,
  }) : super(notifier: controller);

  static PlayerController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PlayerScope>();
    assert(scope != null, 'PlayerScope is missing above this widget');
    return scope!.notifier!;
  }

  /// Read without subscribing, for callbacks.
  static PlayerController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<PlayerScope>();
    return scope!.notifier!;
  }
}
