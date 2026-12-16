import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import 'cover.dart';
import 'flight.dart';
import 'pressable.dart';

/// The bar that stays with you. A ruled strip, not a floating card.
///
/// Its artwork is the landing place for every flight in the app, so it carries
/// the shared key that the cover travels to.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final track = player.current;
    if (track == null) return const SizedBox.shrink();

    return Container(
      decoration: const BoxDecoration(
        color: BColor.inkRaised,
        border: Border(top: BorderSide(color: BColor.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StreamBuilder<Duration>(
            stream: player.positionStream,
            builder: (context, snap) {
              final total = player.duration.inMilliseconds;
              final pos = (snap.data ?? player.player.position).inMilliseconds;
              final f = total <= 0 ? 0.0 : (pos / total).clamp(0.0, 1.0);
              return SizedBox(
                height: 1,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: f,
                  child: const ColoredBox(color: BColor.brass),
                ),
              );
            },
          ),
          Pressable(
            scale: 0.99,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, BSpace.md),
              child: Row(
                children: [
                  Cover(
                    key: CoverFlight.miniArtKey,
                    url: track.art(300),
                    size: 38,
                    radius: BRadius.xs,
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
                          style: BType.serifSmall.copyWith(fontSize: 17, height: 1.1),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artistName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BType.monoSmall.copyWith(fontSize: 9, letterSpacing: 0.8),
                        ),
                      ],
                    ),
                  ),
                  Pressable(
                    haptic: false,
                    scale: 0.9,
                    onTap: () => player.toggle(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: BSpace.md, vertical: BSpace.sm),
                      child: Icon(
                        player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 26,
                        color: BColor.text,
                      ),
                    ),
                  ),
                  Pressable(
                    haptic: false,
                    scale: 0.9,
                    onTap: () => player.next(),
                    child: const Padding(
                      padding: EdgeInsets.only(left: BSpace.sm, top: BSpace.sm, bottom: BSpace.sm),
                      child: Icon(Icons.skip_next_rounded, size: 22, color: BColor.textSoft),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
