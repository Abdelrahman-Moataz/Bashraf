import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import 'catalogue.dart';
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
            color: BColor.ink,
            border: Border(top: BorderSide(color: BColor.brass, width: 1)),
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
                          Text('QUEUE', style: BType.key.copyWith(color: BColor.brass)),
                          const SizedBox(height: BSpace.sm),
                          Text('The running order', style: BType.serifSmall.copyWith(fontSize: 26)),
                        ],
                      ),
                    ),
                    Text(
                      tracks.isEmpty
                          ? 'EMPTY'
                          : '${(current + 1).toString().padLeft(2, '0')} / ${tracks.length.toString().padLeft(2, '0')}',
                      style: BType.monoSmall.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BSpace.lg),
              const Rule(),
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
                            decoration: const BoxDecoration(
                              color: BColor.inkRaised,
                              border: Border(
                                top: BorderSide(color: BColor.brass),
                                bottom: BorderSide(color: BColor.brass),
                              ),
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
                          return Column(
                            key: ValueKey('${t.id}-$i'),
                            children: [
                              Pressable(
                                scale: 0.995,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  player.jumpTo(i);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      BSpace.gutter, BSpace.md, BSpace.sm, BSpace.md),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 30,
                                        child: isCurrent
                                            ? PlayingBars(
                                                color: BColor.brass,
                                                playing: player.playing,
                                                size: 11,
                                              )
                                            : Text(
                                                '${i + 1}'.padLeft(2, '0'),
                                                style: BType.index,
                                              ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: BType.serifSmall.copyWith(
                                                fontSize: 18,
                                                height: 1.1,
                                                color: isCurrent ? BColor.brass : BColor.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              t.artistName.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: BType.monoSmall.copyWith(
                                                  fontSize: 9.5, letterSpacing: 0.8),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: BSpace.sm),
                                      Text(clock(t.duration),
                                          style: BType.monoSmall.copyWith(fontSize: 10.5)),
                                      ReorderableDragStartListener(
                                        index: i,
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: BSpace.md, vertical: BSpace.sm),
                                          child: Icon(Icons.drag_handle_rounded,
                                              size: 18, color: BColor.textFaint),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(left: BSpace.gutter),
                                child: Rule(),
                              ),
                            ],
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
