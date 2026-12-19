import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/library/library_store.dart';
import '../core/player/controller.dart';
import 'catalogue.dart';
import 'cover.dart';
import 'device_art.dart';
import 'credit_sheet.dart';
import 'flight.dart';
import 'format.dart';
import 'nav.dart';
import 'pressable.dart';
import 'queue_sheet.dart';
import 'seek_bar.dart';

/// The player as a route that carries its own artwork in.
///
/// The cover is not drawn on this page until it has arrived: it flies from the
/// strip, and on the way back it collapses into the strip again.
class PlayerRoute extends PageRouteBuilder<Object?> {
  PlayerRoute({required Rect from, required Rect target, required String artUrl})
      : super(
          opaque: false,
          barrierDismissible: false,
          barrierColor: null,
          transitionDuration: const Duration(milliseconds: 640),
          reverseTransitionDuration: const Duration(milliseconds: 520),
          settings: const RouteSettings(name: 'player'),
          pageBuilder: (context, animation, secondary) =>
              PlayerScreen(progress: animation),
          transitionsBuilder: (context, animation, secondary, child) =>
              _Flight(animation: animation, child: child),
        ) {
    PlayerFlight.origin.value = from;
    PlayerFlight.target = target;
    PlayerFlight.artUrl = artUrl;
  }

  @override
  bool didPop(Object? result) {
    // Collapse into the strip, wherever it is now.
    final mini = CoverFlight.miniRect();
    if (mini != null) PlayerFlight.origin.value = mini;
    return super.didPop(result);
  }
}

class _Flight extends StatelessWidget {
  const _Flight({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.inOut,
      reverseCurve: Motion.inOut,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final t = curved.value;
        final rect = Rect.lerp(PlayerFlight.origin.value, PlayerFlight.target, t)!;
        return Stack(
          children: [
            Positioned.fill(child: child),
            if (t < 0.997)
              Positioned.fromRect(
                rect: rect,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: BColor.line.withValues(alpha: (1 - t).clamp(0.0, 1.0)),
                      ),
                    ),
                    child: Image.network(
                      PlayerFlight.artUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const ColoredBox(color: BColor.surfaceHigh),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, required this.progress});

  /// How far the route has travelled: 0 hidden, 1 arrived.
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final track = player.current;
    final width = MediaQuery.of(context).size.width;

    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value;
        // The page goes to ink at once, so nothing of the player's colour ever
        // washes over the list the cover came from. The cover-derived tint only
        // arrives once the plate has landed.
        final ink = (t / 0.16).clamp(0.0, 1.0);
        final tint = ((t - 0.82) / 0.18).clamp(0.0, 1.0);
        final chrome = ((t - 0.48) / 0.52).clamp(0.0, 1.0);
        final arrived = t > 0.996;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: ink,
                  child: const ColoredBox(color: BColor.ink),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: tint,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          player.palette.wash.withValues(alpha: 0.5),
                          Colors.transparent,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.46, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: chrome,
                  child: Transform.translate(
                    offset: Offset(0, (1 - chrome) * 12),
                    child: track == null
                        ? const _NothingPlaying()
                        : _Body(track: track, width: width, arrived: arrived),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(BSpace.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Pressable(
              onTap: () => Navigator.of(context).maybePop(),
              child: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
            ),
            const Spacer(),
            const Rule(),
            const SizedBox(height: BSpace.lg),
            Text('NOTHING PLAYING', style: BType.key.copyWith(color: BColor.brass)),
            const SizedBox(height: BSpace.md),
            Text('The plate is empty.', style: BType.serifSmall),
            const SizedBox(height: BSpace.sm),
            Text('Pick something from the catalogue and it will arrive here.',
                style: BType.body.copyWith(color: BColor.textMute)),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.track, required this.width, required this.arrived});

  final Track track;
  final double width;
  final bool arrived;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final position = player.index + 1;
    final total = player.queue.length;

    // The plate is the hero of this page: whole, never cropped, and sized so
    // the rest of the screen still fits a phone without scrolling. A clipped
    // cover reads as a bug, not as a crop.
    final screenH = MediaQuery.of(context).size.height;
    final side =
        (width * 0.94).clamp(200.0, (screenH - 500).clamp(200.0, 460.0));

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
              child: Row(
                children: [
                  Pressable(
                    haptic: false,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).maybePop();
                    },
                    child: Container(
                      width: BSize.tap,
                      height: BSize.tap,
                      decoration: const BoxDecoration(
                        color: BColor.surface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 26, color: BColor.text),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text('Now playing', style: BType.label),
                    ),
                  ),
                  SizedBox(
                    width: BSize.tap,
                    child: Text(
                      track.isRadio
                          ? 'Live'
                          : (total > 0 ? '$position / $total' : ''),
                      textAlign: TextAlign.right,
                      style: BType.meta,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: side,
                      height: side,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(BRadius.md),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: arrived
                          ? (track.isRadio
                              ? Container(
                                  color: BColor.surfaceHigh,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.podcasts_rounded,
                                          size: side * 0.2, color: BColor.textFaint),
                                      const SizedBox(height: 14),
                                      Text('Live radio', style: BType.meta),
                                    ],
                                  ),
                                )
                              : track.isDevice
                              ? DeviceArt(track: track, size: side)
                              : Image.network(
                                  track.art(600),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const ColoredBox(color: BColor.surfaceHigh),
                                ))
                          : const ColoredBox(color: Colors.transparent),
                    ),
                  ),
                  const SizedBox(height: BSpace.lg),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                track.albumName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BType.meta,
                              ),
                            ),
                            if (player.quality.isNotEmpty && !track.isDevice && !track.isRadio)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: BColor.accentSoft,
                                  borderRadius: BorderRadius.circular(BRadius.full),
                                ),
                                child: Text(
                                  player.quality,
                                  style: BType.meta.copyWith(color: BColor.accent),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: BSpace.xs),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: BType.serif.copyWith(fontSize: 24, height: 1.2),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (track.isDevice) ...[
                                        const DeviceBadge(),
                                        const SizedBox(width: BSpace.sm),
                                      ],
                                      Expanded(
                                        child: Text(
                                          track.artistName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: BType.body.copyWith(color: BColor.textSoft),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (!track.isRadio) Builder(builder: (context) {
                              final liked = LibraryScope.of(context).isLiked(track.id);
                              void toggle() {
                                HapticFeedback.selectionClick();
                                LibraryScope.read(context).toggleLike(track);
                              }
                              return Row(
                                children: [
                                  Semantics(
                                    container: true,
                                    button: true,
                                    label: liked ? 'Liked' : 'Like',
                                    excludeSemantics: true,
                                    child: Pressable(
                                      haptic: false,
                                      onTap: toggle,
                                      child: SizedBox(
                                        width: BSize.tap,
                                        height: BSize.tap,
                                        child: Icon(
                                          liked
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          size: 26,
                                          color: liked ? BColor.accent : BColor.textSoft,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Semantics(
                                    container: true,
                                    button: true,
                                    label: 'Add to a list',
                                    excludeSemantics: true,
                                    child: Pressable(
                                      haptic: false,
                                      onTap: () => showAddToList(context, track),
                                      child: const SizedBox(
                                        width: BSize.tap,
                                        height: BSize.tap,
                                        child: Icon(Icons.add_circle_outline_rounded,
                                            size: 26, color: BColor.textSoft),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: BSpace.md),
                      ],
                    ),
                  ),
                  const SizedBox(height: BSpace.lg),
                  if (track.isRadio)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: BColor.accentSoft,
                              borderRadius: BorderRadius.circular(BRadius.full),
                            ),
                            child: Text('LIVE',
                                style: BType.key.copyWith(
                                    color: BColor.accent, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: BSpace.sm),
                          Expanded(
                            child: player.streamError == null
                                ? Text(
                                    'Playing as it arrives. Nothing is recorded or saved.',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: BType.meta,
                                  )
                                : Text(
                                    player.streamError!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: BType.meta.copyWith(color: BColor.textSoft),
                                  ),
                          ),
                          if (player.streamError != null)
                            LinkWord(
                              label: 'RECONNECT',
                              style: BType.key.copyWith(
                                  color: BColor.brass, letterSpacing: 1.6),
                              onTap: () => player.retryStream(),
                            ),
                        ],
                      ),
                    )
                  else
                    _Progress(player: player),
                  const SizedBox(height: BSpace.md),
                  _Transport(
                    player: player,
                    isDevice: track.isDevice,
                    isRadio: track.isRadio,
                    onQueue: () => showQueueSheet(
                      context,
                      onOpenAlbum: (id) => openAlbum(context, id),
                    ),
                    onCredit: () => showCreditSheet(
                      context,
                      track: track,
                      onOpenArtist: () => openArtist(context, track.artistId),
                      onOpenAlbum: () => openAlbum(context, track.albumId),
                    ),
                  ),
                  const SizedBox(height: BSpace.lg),
                  _NotificationsNote(player: player),
                  const Rule(),
                  _CreditStrip(
                    track: track,
                    onTap: () => showCreditSheet(
                      context,
                      track: track,
                      onOpenArtist: () => openArtist(context, track.artistId),
                      onOpenAlbum: () => openAlbum(context, track.albumId),
                    ),
                  ),
                  const Rule(),
                  if (!track.isRadio) _UpNext(player: player),
                  const SizedBox(height: BSpace.sm),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress, with a ruler above it: the ticks are the track's own scale, so a
/// glance tells you where in the side you are, not only how far along.
class _Progress extends StatelessWidget {
  const _Progress({required this.player});
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
      child: StreamBuilder<Duration>(
        stream: player.positionStream,
        builder: (context, snap) {
          final pos = snap.data ?? player.player.position;
          final total = player.duration;
          final left = total - pos;
          return Column(
            children: [
              SeekBar(position: pos, duration: total, onSeek: player.seekFraction),
              Row(
                children: [
                  Text(clock(pos), style: BType.mono.copyWith(color: BColor.textSoft)),
                  const Spacer(),
                  Text(
                    left.isNegative ? '0:00' : '-${clock(left)}',
                    style: BType.mono,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({
    required this.player,
    required this.onQueue,
    required this.onCredit,
    this.isDevice = false,
    this.isRadio = false,
  });

  final PlayerController player;
  final VoidCallback onQueue;
  final VoidCallback onCredit;
  final bool isDevice;

  /// A live stream has nothing to skip to, so the two skip buttons go away
  /// rather than stopping the station when pressed.
  final bool isRadio;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Queue',
            child: Pressable(
              haptic: false,
              onTap: onQueue,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.queue_music_rounded, size: 24, color: BColor.textSoft),
              ),
            ),
          ),
          const Spacer(),
          if (!isRadio)
          Semantics(
            container: true,
            button: true,
            label: 'Previous track',
            excludeSemantics: true,
            child: Pressable(
            haptic: false,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.previous();
            },
            child: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(Icons.skip_previous_rounded, size: 32, color: BColor.text),
            ),
          ),
          ),
          const SizedBox(width: BSpace.sm),
          Semantics(
            container: true,
            button: true,
            label: player.playing ? 'Pause' : 'Play',
            excludeSemantics: true,
            child: Pressable(
            haptic: false,
            scale: 0.94,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.toggle();
            },
            child: Container(
              width: BSize.transport,
              height: BSize.transport,
              decoration: const BoxDecoration(
                color: BColor.accent,
                shape: BoxShape.circle,
                boxShadow: kSoftShadow,
              ),
              child: Icon(
                player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 36,
                color: Colors.black,
              ),
            ),
          ),
          ),
          if (!isRadio) const SizedBox(width: BSpace.sm),
          if (!isRadio)
          Semantics(
            container: true,
            button: true,
            label: 'Next track',
            excludeSemantics: true,
            child: Pressable(
            haptic: false,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.next();
            },
            child: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(Icons.skip_next_rounded, size: 32, color: BColor.text),
            ),
          ),
          ),
          const Spacer(),
          if (isDevice || isRadio) const SizedBox(width: 48) else
          Semantics(
            button: true,
            label: 'Credit and licence',
            child: Pressable(
              haptic: false,
              onTap: onCredit,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(Icons.info_outline_rounded, size: 24, color: BColor.textSoft),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The licence line that has to travel with every track.
/// Says, on the player itself, that the notification permission is off, and
/// gives him the one route back to it. Silence here looked like a broken app.
class _NotificationsNote extends StatelessWidget {
  const _NotificationsNote({required this.player});

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: player.notifications,
      builder: (context, _) {
        if (player.notifications.granted != false) {
          return const SizedBox.shrink();
        }
        return Column(
          children: [
            const Rule(),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: BSpace.gutter, vertical: BSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'NOTIFICATIONS ARE OFF. THE LOCK SCREEN, THE NOTIFICATION '
                      'CARD AND THE HEADPHONE BUTTON ALL NEED THEM.',
                      style: BType.key.copyWith(
                        color: BColor.textSoft,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: BSpace.md),
                  LinkWord(
                    label: 'OPEN SETTINGS',
                    style: BType.key.copyWith(
                      color: BColor.brass,
                      letterSpacing: 1.8,
                    ),
                    onTap: () => player.notifications.openSettings(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CreditStrip extends StatelessWidget {
  const _CreditStrip({required this.track, required this.onTap});
  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.sm, BSpace.gutter, BSpace.sm),
      child: Pressable(
        haptic: false,
        scale: 0.995,
        onTap: track.isRadio ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: BSpace.sm),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, size: 18, color: BColor.accent),
              const SizedBox(width: BSpace.md),
              Expanded(
                child: Text(
                  track.isRadio
                      ? '${track.artistName} · live radio · directory: radio-browser.info'
                      : track.isDevice
                      ? '${track.artistName} · your own file, on this phone'
                      : '${track.artistName} · ${track.isAudius ? 'Audius · OML' : 'Jamendo · ${licenceLabel(track.licenseUrl)}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BType.meta,
                ),
              ),
              if (!track.isDevice && !track.isRadio) ...[
                const SizedBox(width: BSpace.sm),
                Text('Credit', style: BType.label.copyWith(color: BColor.accent)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// What comes after this. True information in the space under the controls,
/// and it is the way to skip ahead without opening the queue.
class _UpNext extends StatelessWidget {
  const _UpNext({required this.player});
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final queue = player.queue;
    final hasNext = player.index >= 0 && player.index < queue.length - 1;
    final next = hasNext ? queue[player.index + 1] : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.xs, BSpace.gutter, BSpace.md),
      child: Pressable(
        scale: 0.995,
        haptic: false,
        onTap: hasNext
            ? () {
                HapticFeedback.selectionClick();
                player.next();
              }
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: BSpace.sm),
          child: Row(
            children: [
              if (next != null) ...[
                Cover(url: next.art(300), size: 40, radius: BRadius.xs, border: false),
                const SizedBox(width: BSpace.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Up next', style: BType.meta),
                    const SizedBox(height: 3),
                    Text(
                      next == null ? 'Nothing queued after this track' : next.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BType.bodyStrong.copyWith(
                        fontSize: 15,
                        color: next == null ? BColor.textMute : BColor.text,
                      ),
                    ),
                    if (next != null) ...[
                      const SizedBox(height: 2),
                      Text('${next.artistName} · ${clock(next.duration)}', style: BType.meta),
                    ],
                  ],
                ),
              ),
              if (hasNext)
                const Icon(Icons.skip_next_rounded, size: 26, color: BColor.accent),
            ],
          ),
        ),
      ),
    );
  }
}
