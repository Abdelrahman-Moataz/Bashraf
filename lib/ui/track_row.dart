import 'package:flutter/material.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import 'catalogue.dart';
import 'cover.dart';
import 'flight.dart';
import 'format.dart';
import 'playing_bars.dart';
import 'pressable.dart';

/// One line of the catalogue. Numbered, ruled, set in serif: a printed index
/// of tracks rather than a list of cards.
class TrackRow extends StatefulWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.onTap,
    required this.onMore,
    this.number,
    this.isCurrent = false,
    this.isPlaying = false,
    this.showArt = false,
    this.meta,
    this.onDevice = false,
    this.downloading,
  });

  final Track track;
  final VoidCallback onTap;
  final VoidCallback onMore;
  final int? number;
  final bool isCurrent;
  final bool isPlaying;
  final bool showArt;

  /// Appended to the artist line: when it was played, where it came from.
  final String? meta;

  /// On the device, playable with the network off.
  final bool onDevice;

  /// 0 to 1 while it is being kept, null otherwise.
  final double? downloading;

  @override
  State<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends State<TrackRow> {
  final GlobalKey _artKey = GlobalKey();

  void _tap() {
    // The cover you touched is the cover that lands in the strip.
    if (widget.showArt) {
      final rect = CoverFlight.rectOf(_artKey);
      if (rect != null) {
        CoverFlight.toMini(context, from: rect, url: widget.track.art(300));
      }
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.track;
    return Column(
      children: [
        Pressable(
          scale: 0.995,
          onTap: _tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
            child: SizedBox(
              height: widget.showArt ? 62 : 58,
              child: Row(
                children: [
                  if (widget.showArt)
                    Padding(
                      padding: const EdgeInsets.only(right: BSpace.md),
                      child: Cover(
                        key: _artKey,
                        url: track.art(300),
                        size: 40,
                        radius: BRadius.xs,
                      ),
                    )
                  else
                    SizedBox(
                      width: 30,
                      child: widget.isCurrent
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: PlayingBars(
                                color: BColor.brass,
                                playing: widget.isPlaying,
                                size: 12,
                              ),
                            )
                          : Text(
                              '${widget.number ?? track.position}'.padLeft(2, '0'),
                              style: BType.index,
                            ),
                    ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BType.serifSmall.copyWith(
                            fontSize: 18,
                            height: 1.1,
                            color: widget.isCurrent ? BColor.brass : BColor.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          // With a meta line (a time, a source) the album gives
                          // way to it: the row is about when, not which record.
                          (widget.meta != null
                                  ? '${track.artistName} · ${widget.meta}'
                                  : (widget.showArt
                                      ? '${track.artistName} · ${track.albumName}'
                                      : track.artistName))
                              .toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BType.monoSmall.copyWith(fontSize: 9.5, letterSpacing: 0.8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: BSpace.sm),
                  if (widget.downloading != null)
                    Padding(
                      padding: const EdgeInsets.only(right: BSpace.sm),
                      child: Text(
                        '${(widget.downloading! * 100).round()}%',
                        style: BType.monoSmall.copyWith(
                            fontSize: 9, color: BColor.brass),
                      ),
                    )
                  else if (widget.onDevice)
                    Padding(
                      padding: const EdgeInsets.only(right: BSpace.sm),
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: Container(width: 5, height: 5, color: BColor.brass),
                      ),
                    ),
                  Text(clock(track.duration), style: BType.monoSmall.copyWith(fontSize: 10.5)),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onMore,
                    child: const Padding(
                      padding: EdgeInsets.only(left: BSpace.md, top: 12, bottom: 12),
                      child: Icon(Icons.more_horiz_rounded, size: 18, color: BColor.textFaint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: BSpace.gutter),
          child: Rule(),
        ),
      ],
    );
  }
}
