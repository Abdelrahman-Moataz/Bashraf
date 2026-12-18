import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import 'catalogue.dart';
import 'cover.dart';
import 'format.dart';
import 'playing_bars.dart';
import 'pressable.dart';
import 'skeleton.dart';

/// The queue, set as a ruled index you can reorder: drag a line to move it,
/// press a line to play it, and the playing line is the only brass in the list.
Future<void> showQueueSheet(BuildContext context, {void Function(String albumId)? onOpenAlbum}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _QueueSheet(),
  );
}

class _QueueSheet extends StatelessWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final tracks = player.queue;
    final current = player.index;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.4,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: BColor.inkRaised,
            borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Queue', style: BType.title),
                          const SizedBox(height: 2),
                          Text(
                            tracks.isEmpty
                                ? 'Nothing queued'
                                : '${current + 1} of ${tracks.length} · the running order',
                            style: BType.meta,
                          ),
                        ],
                      ),
                    ),

                  ],
                ),
              ),
              const SizedBox(height: BSpace.md),
              Expanded(
                child: tracks.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(BSpace.gutter),
                        child: RuledEmpty(
                          label: 'Queue',
                          title: 'Nothing is queued.',
                          note: 'Play an album, a genre or a mood and its tracks line up here.',
                        ),
                      )
                    : ReorderableListView.builder(
                        scrollController: scrollController,
                        buildDefaultDragHandles: false,
                        padding: const EdgeInsets.only(bottom: BSpace.xxl),
                        itemCount: tracks.length,
                        proxyDecorator: (child, index, animation) => Material(
                          color: Colors.transparent,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                            decoration: BoxDecoration(
                              color: BColor.surfaceHigh,
                              borderRadius: BorderRadius.circular(BRadius.lg),
                              border: Border.all(color: BColor.accentDim),
                            ),
                            child: child,
                          ),
                        ),
                        onReorder: (oldIndex, newIndex) {
                          HapticFeedback.selectionClick();
                          final to = newIndex > oldIndex ? newIndex - 1 : newIndex;
                          player.reorder(oldIndex, to);
                        },
                        itemBuilder: (context, i) {
                          final t = tracks[i];
                          final isCurrent = i == current;
                          return Padding(
                            key: ValueKey('${t.id}-$i'),
                            padding: const EdgeInsets.symmetric(horizontal: BSpace.md),
                            child: Pressable(
                              scale: 1,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                player.jumpTo(i);
                              },
                              child: Container(
                                height: 64,
                                padding: const EdgeInsets.only(left: BSpace.xs, right: BSpace.xs),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 28,
                                      child: isCurrent
                                          ? PlayingBars(
                                              color: BColor.accent,
                                              playing: player.playing,
                                              size: 13,
                                            )
                                          : Text(
                                              '${i + 1}'.padLeft(2, '0'),
                                              style: BType.index,
                                            ),
                                    ),
                                    const SizedBox(width: BSpace.sm),
                                    Cover(
                                      url: t.art(300),
                                      size: 40,
                                      radius: BRadius.xs,
                                      border: false,
                                    ),
                                    const SizedBox(width: BSpace.md),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: BType.bodyStrong.copyWith(
                                              fontSize: 15,
                                              color: isCurrent ? BColor.accent : BColor.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              if (t.isDevice) ...[
                                                const DeviceBadge(compact: true),
                                                const SizedBox(width: BSpace.sm),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  t.artistName,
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
                                    const SizedBox(width: BSpace.sm),
                                    Text(
                                      t.isRadio ? 'LIVE' : clock(t.duration),
                                      style: BType.mono.copyWith(
                                        color: t.isRadio ? BColor.accent : null,
                                        fontWeight: t.isRadio ? FontWeight.w700 : null,
                                      ),
                                    ),
                                    ReorderableDragStartListener(
                                      index: i,
                                      child: const SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: Icon(Icons.drag_handle_rounded,
                                            size: 20, color: BColor.textMute),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
