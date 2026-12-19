import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../api/models.dart';
import '../api/radio_access.dart';
import '../downloads/downloads.dart';

/// Owns playback. audio_service publishes what the lock screen, the notification
/// and headphone buttons read: title, artist, cover, duration, play state.
class BashrafHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  BashrafHandler() {
    _wire();
  }

  final AudioPlayer player = AudioPlayer();
  List<Track> tracks = const [];
  int index = -1;

  /// What is actually coming down the wire right now: FLAC when the track has
  /// it, MP3 when it does not. The interface says which.
  String quality = '';

  /// Set when a stream refused or dropped. The player shows it instead of
  /// pretending to play, and offers to try again.
  String? streamError;

  /// Set at boot. When a track is on the device it is played from the file,
  /// which is what makes the app work with no network at all.
  DownloadStore? downloads;

  AudioSource _sourceFor(Track t) {
    final local = downloads?.localPath(t.id);
    if (local != null) return AudioSource.file(local, tag: _media(t));
    return AudioSource.uri(Uri.parse(t.audio), tag: _media(t));
  }

  Track? get current => (index >= 0 && index < tracks.length) ? tracks[index] : null;

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlaybackEvent>? _errorSub;

  Future<void> _wire() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          if (event.type == AudioInterruptionType.pause) player.pause();
        }
      });
    } catch (_) {
      // Audio focus is a nicety; playback still works without it.
    }

    _stateSub = player.playerStateStream.listen((s) {
      _broadcast();
      if (s.processingState == ProcessingState.completed) {
        // Move on by itself at the end of a track, like any player should.
        if (index < tracks.length - 1) {
          skipToNext();
        } else {
          player.pause();
        }
      }
    });
    // A live stream that drops reports it here and nowhere else.
    _posSub = player.positionStream.listen((_) => _broadcast());
    _errorSub = player.playbackEventStream.listen(
      (_) {},
      onError: (Object e) {
        final message = '$e';
        if (current?.isRadio == true) {
          streamError = message.contains('Cleartext') || message.contains('cleartext')
              ? 'This station sends plain http, which the phone refused.'
              : 'The stream stopped.';
        }
        _broadcast();
      },
    );
    _durSub = player.durationStream.listen((_) => _broadcast());
  }

  void _broadcast() {
    final state = player.playerState;
    // A live stream cannot be skipped, stopped, or scrubbed: it offers play
    // and pause and nothing else, here and on the lock screen.
    final live = current?.isRadio == true;
    playbackState.add(PlaybackState(
      controls: [
        if (!live) MediaControl.skipToPrevious,
        if (state.playing) MediaControl.pause else MediaControl.play,
        if (!live) MediaControl.skipToNext,
      ],
      systemActions: live ? const {} : const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (state.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: state.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: index < 0 ? null : index,
    ));
  }

  /// Loads a queue and starts at [start].
  Future<void> start(List<Track> list, int start) async {
    tracks = list;
    queue.add(list.map(_media).toList());
    await skipToQueueItem(start);
  }

  /// Reorders the queue without interrupting what is playing.
  Future<void> move(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= tracks.length) return;
    final playing = current?.id;
    final list = List<Track>.from(tracks);
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), moved);
    tracks = list;
    final now = list.indexWhere((t) => t.id == playing);
    if (now >= 0) index = now;
    queue.add(list.map(_media).toList());
    _broadcast();
  }

  /// Puts a saved queue back exactly where he left it, loaded and paused.
  Future<void> restore(List<Track> list, int at, Duration position) async {
    if (list.isEmpty) return;
    tracks = list;
    index = at.clamp(0, list.length - 1);
    queue.add(list.map(_media).toList());
    final track = tracks[index];
    mediaItem.add(_media(track));
    try {
      await player.setAudioSource(_sourceFor(track));
      await player.seek(position);
    } catch (_) {
      // A dead stream leaves the queue loaded and paused; nothing wedged.
    }
    _broadcast();
  }

  @override
  Future<void> skipToQueueItem(int i) async {
    if (i < 0 || i >= tracks.length) return;
    index = i;
    final track = tracks[i];
    mediaItem.add(_media(track));

    // A live station: try the secure address first, since most hosts publish
    // one even when the directory lists the plain one, and fall back to the
    // address the directory gave. A station that refuses both says so.
    if (track.isRadio) {
      final candidates = RadioAccess.candidates(track.audio);
      if (candidates.isEmpty) {
        streamError = 'This station has no address to play.';
        _broadcast();
        return;
      }
      Object? last;
      for (final url in candidates) {
        try {
          await player.setAudioSource(
              AudioSource.uri(Uri.parse(url), tag: _media(track)));
          quality = track.qualityLabel;
          streamError = null;
          await player.play();
          _broadcast();
          return;
        } catch (e) {
          last = e;
        }
      }
      final message = '$last';
      streamError = message.contains('leartext')
          ? 'This station only sends plain http, and the phone refused it.'
          : RadioAccess.hasNoFallback(track.audio)
              ? 'This station has no secure stream, so it cannot play here.'
              : 'This station did not answer.';
      _broadcast();
      return;
    }

    try {
      // The best format the catalogue has, then the guaranteed one. A track
      // that is missing its lossless copy still plays.
      final onDevice = downloads?.localPath(track.id) != null;
      await player.setAudioSource(_sourceFor(track));
      quality = onDevice ? '${track.qualityLabel} · ON DEVICE' : track.qualityLabel;
      streamError = null;
      await player.play();
    } catch (e) {
      final fallback = track.fallbackAudio;
      if (fallback != null) {
        try {
          await player.setAudioSource(AudioSource.uri(
            Uri.parse(fallback),
            tag: _media(track),
          ));
          quality = 'MP3 128';
          streamError = null;
          await player.play();
          return;
        } catch (_) {
          // fall through to the quiet failure below
        }
      }
      // A dead stream should not wedge the queue, and it must not look like
      // it is playing: say so, and let him ask for it again.
      if (track.isRadio) {
        final message = '$e';
        streamError = message.contains('leartext')
            ? 'This station sends plain http, which the phone refused.'
            : 'This station did not answer.';
      }
      _broadcast();
    }
  }

  MediaItem _media(Track t) => MediaItem(
        id: t.id,
        title: t.name,
        artist: t.artistName,
        album: t.albumName,
        artUri: t.art(600).isEmpty ? null : Uri.parse(t.art(600)),
        duration: t.duration,
        extras: {
          'shareUrl': t.shareUrl,
          'shortUrl': t.shortUrl,
          'license': t.licenseUrl,
          'albumId': t.albumId,
          'artistId': t.artistId,
        },
      );

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    // Nothing to skip to on a live stream, and stopping it is worse than
    // doing nothing.
    if (current?.isRadio == true) return;
    if (index < tracks.length - 1) {
      await skipToQueueItem(index + 1);
    } else {
      await player.seek(Duration.zero);
      await player.pause();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (current?.isRadio == true) return;
    if (player.position > const Duration(seconds: 3) || index <= 0) {
      await player.seek(Duration.zero);
    } else {
      await skipToQueueItem(index - 1);
    }
  }

  /// Asks the same station for its stream again.
  Future<void> retryStream() async {
    streamError = null;
    _broadcast();
    if (index >= 0) await skipToQueueItem(index);
  }

  Future<void> disposePlayer() async {
    await _errorSub?.cancel();
    await _stateSub?.cancel();
    await _posSub?.cancel();
    await _durSub?.cancel();
    await player.dispose();
  }
}
