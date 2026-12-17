import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import 'cover.dart';
import 'flight.dart';
import 'pressable.dart';

/// The now-playing bar: a small strip above the tab bar, tappable to open the
/// full player, with its own play and next so he never has to leave a list.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final track = player.current;
    if (track == null) return const SizedBox.shrink();

    return Semantics(
      container: true,
      label: 'Now playing ${track.name} by ${track.artistName}',
      child: Container(
        margin: const EdgeInsets.fromLTRB(BSpace.sm, 0, BSpace.sm, BSpace.sm),
        decoration: BoxDecoration(
          color: BColor.surfaceHigh,
          borderRadius: BorderRadius.circular(BRadius.sm),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pressable(
              scale: 1,
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(BSpace.sm, BSpace.sm, BSpace.xs, BSpace.sm),
                child: Row(
                  children: [
                    Cover(
                      key: CoverFlight.miniArtKey,
                      url: track.art(300),
                      size: 40,
                      radius: BRadius.xs,
                      border: false,
                    ),
                    const SizedBox(width: BSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BType.bodyStrong.copyWith(fontSize: 14.5),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            track.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BType.meta,
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      container: true,
                      button: true,
                      label: player.playing ? 'Pause' : 'Play',
                      excludeSemantics: true,
                      child: Pressable(
                        haptic: false,
                        scale: 0.92,
                        onTap: () => player.toggle(),
                        child: SizedBox(
                          width: BSize.tap,
                          height: BSize.tap,
                          child: Icon(
                            player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 26,
                            color: BColor.text,
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      container: true,
                      button: true,
                      label: 'Next track',
                      excludeSemantics: true,
                      child: Pressable(
                        haptic: false,
                        scale: 0.9,
                        onTap: () => player.next(),
                        child: const SizedBox(
                          width: 40,
                          height: BSize.tap,
                          child: Icon(Icons.skip_next_rounded, size: 24, color: BColor.text),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (context, snap) {
                final total = player.duration.inMilliseconds;
                final pos = (snap.data ?? player.player.position).inMilliseconds;
                final f = total <= 0 ? 0.0 : (pos / total).clamp(0.0, 1.0);
                return SizedBox(
                  height: 2,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: f,
                    child: const ColoredBox(color: BColor.accent),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
