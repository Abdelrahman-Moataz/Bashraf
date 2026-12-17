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

/// One track, as a card: the art, the name, the artist, and a play button you
/// can hit without aiming. The whole card is still the target it always was.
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
    this.fromDevice = false,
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

  /// A song that lives on his phone rather than in a catalogue.
  final bool fromDevice;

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
    final width = MediaQuery.of(context).size.width;
    final showClock = width >= 370;

    final deviceFlag = widget.fromDevice || track.isDevice;
    final second = widget.meta != null
        ? '${track.artistName} · ${widget.meta}'
        : (widget.showArt ? '${track.artistName} · ${track.albumName}' : track.artistName);

    return Semantics(
      container: true,
      button: true,
      label: '${track.name}, ${track.artistName}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
        child: Pressable(
          scale: 1,
          onTap: _tap,
          child: Container(
            height: BSize.row,
            padding: const EdgeInsets.only(left: BSpace.xs, right: BSpace.xs),
            child: Row(
              children: [
                if (widget.showArt)
                  Padding(
                    padding: const EdgeInsets.only(right: BSpace.md),
                    child: Cover(
                      key: _artKey,
                      url: track.art(300),
                      size: BSize.rowArt,
                      radius: BRadius.xs,
                      border: false,
                    ),
                  )
                else
                  SizedBox(
                    width: 30,
                    child: widget.isCurrent
                        ? Center(
                            child: PlayingBars(
                              color: BColor.accent,
                              playing: widget.isPlaying,
                              size: 13,
                            ),
                          )
                        : Center(
                            child: Text(
                              '${widget.number ?? track.position}'.padLeft(2, '0'),
                              style: BType.index,
                            ),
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
                        style: BType.bodyStrong.copyWith(
                          fontSize: 15.5,
                          color: widget.isCurrent ? BColor.accent : BColor.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (deviceFlag)
                          Padding(
                            padding: const EdgeInsets.only(right: BSpace.sm),
                            child: const DeviceBadge(compact: true),
                          )
                        else if (widget.downloading != null)
                            Padding(
                              padding: const EdgeInsets.only(right: BSpace.sm),
                              child: Text(
                                '${(widget.downloading! * 100).round()}%',
                                style: BType.meta.copyWith(color: BColor.accent),
                              ),
                            )
                          else if (widget.onDevice)
                            Padding(
                              padding: const EdgeInsets.only(right: BSpace.xs),
                              child: Icon(Icons.download_done_rounded,
                                  size: 13, color: BColor.accent),
                            ),
                          Expanded(
                            child: Text(
                              second,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: BType.meta,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (showClock)
                  Padding(
                    padding: const EdgeInsets.only(left: BSpace.sm),
                    child: Text(clock(track.duration), style: BType.meta),
                  ),
                Semantics(
                  container: true,
                  button: true,
                  label: 'More options for ${track.name}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onMore,
                    child: const SizedBox(
                      width: 40,
                      height: BSize.tap,
                      child: Center(
                        child: Icon(Icons.more_horiz_rounded,
                            size: 20, color: BColor.textMute),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
