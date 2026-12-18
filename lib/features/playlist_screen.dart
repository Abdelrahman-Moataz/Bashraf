import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/library/library_store.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/cover.dart';
import '../ui/mini_player.dart';
import '../ui/nav.dart';
import '../ui/skeleton.dart';
import '../ui/pressable.dart';

/// One list he made: the tracks in his order, and the ways to change it.
class PlaylistScreen extends StatelessWidget {
  const PlaylistScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context) {
    final library = LibraryScope.of(context);
    final player = PlayerScope.of(context);
    final list = library.byId(playlistId);

    if (list == null) {
      return Scaffold(
        backgroundColor: BColor.ink,
        body: Center(
          child: Text('This list is gone.', style: BType.meta),
        ),
      );
    }

    final tracks = list.tracks;
    final total = tracks.fold(Duration.zero, (a, t) => a + t.duration);

    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  BSpace.xs, BSpace.sm, BSpace.gutter, 0),
              child: Row(
                children: [
                  Pressable(
                    haptic: false,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.chevron_left_rounded,
                          size: 28, color: BColor.text),
                    ),
                  ),
                  const Spacer(),
                  Pressable(
                    haptic: false,
                    onTap: () => _menu(context, library, list),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.more_horiz_rounded,
                          size: 24, color: BColor.text),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  BSpace.gutter, BSpace.xs, BSpace.gutter, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('List', style: BType.meta),
                  const SizedBox(height: 4),
                  Text(list.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BType.display.copyWith(fontSize: 34)),
                  const SizedBox(height: 6),
                  Text(
                    tracks.isEmpty
                        ? 'Nothing in it yet'
                        : '${tracks.length} ${tracks.length == 1 ? 'track' : 'tracks'} · ${span(total)}',
                    style: BType.meta,
                  ),
                ],
              ),
            ),
            if (tracks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    BSpace.gutter, BSpace.gutter, BSpace.gutter, BSpace.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: PaperButton(
                        label: 'Play',
                        icon: Icons.play_arrow_rounded,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          player.play(tracks, 0);
                          openPlayer(context);
                        },
                      ),
                    ),
                    const SizedBox(width: BSpace.gutter),
                    Expanded(
                      child: PaperButton(
                        label: 'Shuffle',
                        icon: Icons.shuffle_rounded,
                        filled: false,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          final shuffled = List.of(tracks)..shuffle();
                          player.play(shuffled, 0);
                          openPlayer(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            const _Rule(),
            Expanded(
              child: tracks.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                          BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                      child: RuledEmpty(
                        label: 'Empty',
                        title: 'Nothing in this list.',
                        note: 'Add a track from its menu, or from the player, '
                            'and it lands here in the order you put it.',
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: EdgeInsets.zero,
                      buildDefaultDragHandles: false,
                      itemCount: tracks.length,
                      onReorder: (from, to) =>
                          library.moveTrack(list.id, from, to),
                      proxyDecorator: (child, index, animation) => Material(
                        color: BColor.inkRaised,
                        child: child,
                      ),
                      itemBuilder: (context, i) {
                        final t = tracks[i];
                        final current = player.current?.id == t.id;
                        return Padding(
                          key: ValueKey('${list.id}-${t.id}-$i'),
                          padding: const EdgeInsets.only(left: BSpace.gutter),
                          child: Container(
                            height: 64,
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: BColor.line, width: 1),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 22,
                                  child: Text('${i + 1}',
                                      style: BType.meta),
                                ),
                                Pressable(
                                  scale: 1,
                                  onTap: () {
                                    player.play(tracks, i);
                                    openPlayer(context);
                                  },
                                  child: Row(
                                    children: [
                                      Cover(url: t.art(200), size: 42, radius: BRadius.sm),
                                      const SizedBox(width: BSpace.gutter),
                                      SizedBox(
                                        width: MediaQuery.of(context).size.width - 210,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(t.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: BType.bodyStrong.copyWith(
                                                    fontSize: 15,
                                                    color: current
                                                        ? BColor.accent
                                                        : BColor.text)),
                                            const SizedBox(height: 2),
                                            Text(t.artistName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: BType.meta),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                ReorderableDragStartListener(
                                  index: i,
                                  child: const SizedBox(
                                    width: 40,
                                    height: 64,
                                    child: Icon(Icons.drag_handle_rounded,
                                        size: 20, color: BColor.textFaint),
                                  ),
                                ),
                                Pressable(
                                  haptic: false,
                                  onTap: () => library
                                      .removeFromPlaylist(list.id, t.id),
                                  child: const SizedBox(
                                    width: 44,
                                    height: 64,
                                    child: Icon(Icons.close_rounded,
                                        size: 18, color: BColor.textMute),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _menu(
      BuildContext context, Library library, Playlist list) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: BColor.inkRaised,
          borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _item(ctx, 'Rename', 'rename'),
              _item(ctx, 'Delete this list', 'delete', danger: true),
              const SizedBox(height: BSpace.sm),
            ],
          ),
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    if (action == 'rename') {
      final name = await askListName(context, initial: list.name);
      if (name == null) return;
      library.renamePlaylist(list.id, name);
    } else if (action == 'delete') {
      final sure = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: BColor.inkRaised,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BRadius.lg)),
          title: Text('Delete "${list.name}"?', style: BType.title),
          content: Text(
            'The list goes. The tracks stay in the catalogue and anything '
            'liked stays liked.',
            style: BType.meta,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Keep',
                  style: BType.label.copyWith(color: BColor.textMute)),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('Delete',
                  style: BType.label.copyWith(color: BColor.accent)),
            ),
          ],
        ),
      );
      if (sure == true) {
        library.deletePlaylist(list.id);
        if (context.mounted) Navigator.of(context).maybePop();
      }
    }
  }

  Widget _item(BuildContext ctx, String label, String value,
      {bool danger = false}) {
    return Pressable(
      haptic: false,
      onTap: () => Navigator.of(ctx).pop(value),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
        alignment: Alignment.centerLeft,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: BColor.line, width: 1)),
        ),
        child: Text(label,
            style: BType.body.copyWith(
                color: danger ? BColor.accent : BColor.text)),
      ),
    );
  }
}

String span(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h > 0) return '${h} hr ${m.toString().padLeft(2, '0')} min';
  return '$m min';
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: const EdgeInsets.only(top: BSpace.sm),
        color: BColor.line,
      );
}
