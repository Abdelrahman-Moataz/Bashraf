import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/library/library_store.dart';
import '../core/player/controller.dart';
import 'catalogue.dart';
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

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: BSpace.sm),
              child: Row(
                children: [
                  Pressable(
                    haptic: false,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).maybePop();
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(BSpace.sm),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          size: 26, color: BColor.text),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text('NOW PLAYING',
                          style: BType.key.copyWith(letterSpacing: 2.4)),
                    ),
                  ),
                  SizedBox(
                    width: 52,
                    child: Text(
                      total > 0
                          ? '${position.toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}'
                          : '',
                      textAlign: TextAlign.right,
                      style: BType.monoSmall.copyWith(fontSize: 9.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Rule(),
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: width,
                    height: width,
                    child: arrived
                        ? Image.network(
                            track.art(600),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const ColoredBox(color: BColor.surfaceHigh),
                          )
                        : const ColoredBox(color: Colors.transparent),
                  ),
                  const Rule(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('TRACK',
                                style: BType.key.copyWith(color: BColor.brass)),
                            if (player.quality.isNotEmpty) ...[
                              const SizedBox(width: BSpace.md),
                              // Its own small plate, so the line reads as a label
                              // and a value rather than a row of codes.
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  border: Border.all(color: BColor.brassDim),
                                ),
                                child: Text(
                                  player.quality,
                                  style: BType.key.copyWith(
                                    fontSize: 8.5,
                                    letterSpacing: 1.1,
                                    color: BColor.textSoft,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: BSpace.md),
                            Expanded(
                              child: Text(
                                track.albumName.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BType.key,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: BSpace.md),
                        Text(
                          track.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: BType.serif.copyWith(fontSize: 34, height: 1.02),
                        ),
                        const SizedBox(height: BSpace.sm),
                        Text(
                          track.artistName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BType.monoSmall.copyWith(color: BColor.textSoft),
                        ),
                        const SizedBox(height: BSpace.md),
                        // The two things he can do with this track, said as
                        // words rather than drawn as icons.
                        Row(
                          children: [
                            Builder(builder: (context) {
                              final liked =
                                  LibraryScope.of(context).isLiked(track.id);
                              void toggle() {
                                HapticFeedback.selectionClick();
                                LibraryScope.read(context).toggleLike(track);
                              }

                              // The word alone read as a caption. The mark
                              // beside it is the state: an empty rule when the
                              // track is not kept, a filled stamp when it is.
                              return Row(
                                children: [
                                  _LikeMark(filled: liked, onTap: toggle),
                                  const SizedBox(width: BSpace.sm),
                                  LinkWord(
                                    label: liked ? 'LIKED' : 'LIKE',
                                    style: BType.key.copyWith(
                                      color:
                                          liked ? BColor.brass : BColor.text,
                                      letterSpacing: 1.8,
                                    ),
                                    onTap: toggle,
                                  ),
                                ],
                              );
                            }),
                            const SizedBox(width: BSpace.xxl),
                            LinkWord(
                              label: 'ADD TO LIST',
                              style: BType.key.copyWith(
                                color: BColor.text,
                                letterSpacing: 1.8,
                              ),
                              onTap: () => showAddToList(context, track),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: BSpace.xxl),
                  _Progress(player: player),
                  const SizedBox(height: BSpace.md),
                  _Transport(
                    player: player,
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
                  _UpNext(player: player),
                  const SizedBox(height: BSpace.xxl),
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
          final f = total.inMilliseconds <= 0
              ? 0.0
              : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
          final left = total - pos;
          return Column(
            children: [
              _Ticks(fraction: f),
              const SizedBox(height: BSpace.sm),
              SeekBar(position: pos, duration: total, onSeek: player.seekFraction),
              const SizedBox(height: BSpace.xs),
              Row(
                children: [
                  Text(clock(pos),
                      style: BType.mono.copyWith(color: BColor.textSoft, fontSize: 11)),
                  const Spacer(),
                  Text(
                    left.isNegative ? '0:00' : '-${clock(left)}',
                    style: BType.mono.copyWith(color: BColor.textMute, fontSize: 11),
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

class _Ticks extends StatelessWidget {
  const _Ticks({required this.fraction, this.count = 40});
  final double fraction;
  final int count;

  @override
  Widget build(BuildContext context) {
    final passed = (fraction * count).floor();
    return SizedBox(
      height: 7,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == count - 1 ? 0 : 3),
                child: Container(
                  height: i % 10 == 0 ? 7 : (i % 5 == 0 ? 5 : 3),
                  color: i <= passed ? BColor.brassDim : BColor.line,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.player, required this.onQueue, required this.onCredit});

  final PlayerController player;
  final VoidCallback onQueue;
  final VoidCallback onCredit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
      child: Row(
        children: [
          Pressable(
            onTap: onQueue,
            child: Text('QUEUE', style: BType.key.copyWith(letterSpacing: 1.8)),
          ),
          const Spacer(),
          Pressable(
            haptic: false,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.previous();
            },
            child: const Padding(
              padding: EdgeInsets.all(BSpace.sm),
              child: Icon(Icons.skip_previous_rounded, size: 30, color: BColor.textSoft),
            ),
          ),
          const SizedBox(width: BSpace.md),
          Pressable(
            haptic: false,
            scale: 0.94,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.toggle();
            },
            // An ellipse, not a pill: a plate pressed into an oval, which keeps
            // the ruled strip's geometry while giving the transport one soft
            // shape to hold.
            child: Container(
              width: 76,
              height: 58,
              decoration: const BoxDecoration(
                color: BColor.text,
                borderRadius: BorderRadius.all(Radius.elliptical(38, 29)),
              ),
              child: Icon(
                player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 32,
                color: BColor.ink,
              ),
            ),
          ),
          const SizedBox(width: BSpace.md),
          Pressable(
            haptic: false,
            onTap: () {
              HapticFeedback.mediumImpact();
              player.next();
            },
            child: const Padding(
              padding: EdgeInsets.all(BSpace.sm),
              child: Icon(Icons.skip_next_rounded, size: 30, color: BColor.textSoft),
            ),
          ),
          const Spacer(),
          Pressable(
            onTap: onCredit,
            child: Text('CREDIT', style: BType.key.copyWith(letterSpacing: 1.8)),
          ),
        ],
      ),
    );
  }
}

/// The licence line that has to travel with every track.
/// A small brass lozenge: empty when the track is not kept, filled and stamped
/// when it is. It is a target in its own right, not decoration.
class _LikeMark extends StatelessWidget {
  const _LikeMark({required this.filled, required this.onTap});

  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: Transform.rotate(
            angle: 0.7853981634,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Motion.out,
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: filled ? BColor.brass : Colors.transparent,
                border: Border.all(
                  color: filled ? BColor.brass : BColor.textSoft,
                  width: 1.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
    return Pressable(
      haptic: false,
      scale: 1,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, BSpace.md),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${track.artistName.toUpperCase()}  ·  JAMENDO  ·  ${licenceLabel(track.licenseUrl).toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BType.monoSmall.copyWith(fontSize: 9, letterSpacing: 0.8),
              ),
            ),
            const SizedBox(width: BSpace.sm),
            Text('COLOPHON',
                style: BType.key.copyWith(fontSize: 9, color: BColor.brass)),
          ],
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

    return Pressable(
      scale: 0.995,
      haptic: false,
      onTap: hasNext
          ? () {
              HapticFeedback.selectionClick();
              player.next();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, BSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('UP NEXT', style: BType.key.copyWith(color: BColor.brass)),
                const SizedBox(width: BSpace.md),
                const Expanded(child: Rule()),
                const SizedBox(width: BSpace.md),
                Text(hasNext ? 'SKIP' : 'END', style: BType.key),
              ],
            ),
            const SizedBox(height: BSpace.sm),
            Text(
              next == null ? 'Nothing queued after this track' : next.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BType.serifSmall.copyWith(
                fontSize: 19,
                color: next == null ? BColor.textMute : BColor.text,
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 2),
              Text(
                '${next.artistName.toUpperCase()}  ·  ${clock(next.duration)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BType.monoSmall.copyWith(fontSize: 9.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
