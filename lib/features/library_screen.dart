import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/library/library_store.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

/// What he keeps. Everything on this page is on the device: it opens with the
/// network off, and it is the same after a restart.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = LibraryScope.of(context);
    final player = PlayerScope.of(context);
    final liked = library.liked;
    final recent = library.recent;
    final playlists = library.playlists;
    final resume = library.resume;

    return Scaffold(
      backgroundColor: BColor.ink,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BASHRAF',
                            style: BType.key.copyWith(
                                color: BColor.text, fontSize: 13, letterSpacing: 6)),
                        const SizedBox(height: BSpace.md),
                        Text('Library', style: BType.serif.copyWith(fontSize: 34)),
                        const SizedBox(height: BSpace.sm),
                        Text('KEPT ON THIS DEVICE',
                            style: BType.monoSmall.copyWith(fontSize: 9.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: BSpace.lg),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
                    child: Rule(),
                  ),
                ],
              ),
            ),
          ),

          // Where he stopped, if he stopped anywhere.
          if (resume != null && resume.track != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    BSpace.gutter, BSpace.xxl, BSpace.gutter, 0),
                child: _PickUp(resume: resume, player: player),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: SectionMark(
              number: 'I',
              label: 'Liked',
              trailing: liked.isEmpty ? null : '${liked.length}',
            ),
          ),
          if (liked.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                child: RuledEmpty(
                  label: 'Nothing yet',
                  title: 'No tracks liked.',
                  note: 'The LIKE word on the player keeps a track here, and it stays '
                      'after the app closes.',
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: liked.length,
              itemBuilder: (context, i) {
                final t = liked[i];
                return TrackRow(
                  track: t,
                  showArt: true,
                  isCurrent: player.current?.id == t.id,
                  isPlaying: player.playing,
                  onTap: () => player.play(liked, i),
                  onMore: () => showTrackMenu(context, t),
                );
              },
            ),

          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: SectionMark(
              number: 'II',
              label: 'Lists',
              trailing: playlists.isEmpty ? null : '${playlists.length}',
            ),
          ),
          if (playlists.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                child: RuledEmpty(
                  label: 'Nothing yet',
                  title: 'No lists yet.',
                  note: 'A list is made from a track menu, or from the player, and '
                      'lives here with everything else.',
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: playlists.length,
              itemBuilder: (context, i) {
                final p = playlists[i];
                return Column(
                  children: [
                    Pressable(
                      scale: 0.995,
                      onTap: p.tracks.isEmpty
                          ? null
                          : () => player.play(p.tracks, 0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: BSpace.gutter, vertical: BSpace.md),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 26,
                              child: Text('${i + 1}'.padLeft(2, '0'),
                                  style: BType.index),
                            ),
                            Expanded(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BType.serifSmall.copyWith(fontSize: 20),
                              ),
                            ),
                            Text(
                              p.tracks.isEmpty
                                  ? 'EMPTY'
                                  : '${p.tracks.length} TRACKS',
                              style: BType.monoSmall.copyWith(fontSize: 9.5),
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

          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: SectionMark(
              number: 'III',
              label: 'Recently played',
              trailing: recent.isEmpty ? null : '${recent.length}',
            ),
          ),
          if (recent.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                child: RuledEmpty(
                  label: 'History',
                  title: 'Nothing played yet.',
                  note: 'Every track he plays is written down here, newest first.',
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: recent.length,
              itemBuilder: (context, i) {
                final e = recent[i];
                return TrackRow(
                  track: e.track,
                  showArt: true,
                  meta: _when(e.at),
                  isCurrent: player.current?.id == e.track.id,
                  isPlaying: player.playing,
                  onTap: () => player.play(
                    recent.map((x) => x.track).toList(),
                    i,
                  ),
                  onMore: () => showTrackMenu(context, e.track),
                );
              },
            ),
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        ],
      ),
    );
  }

  static String _when(DateTime at) {
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return 'JUST NOW';
    if (d.inMinutes < 60) return '${d.inMinutes} MIN AGO';
    if (d.inHours < 24) return '${d.inHours} HR AGO';
    if (d.inDays == 1) return 'YESTERDAY';
    if (d.inDays < 7) return '${d.inDays} DAYS AGO';
    return '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
  }
}

/// The card at the top of the library: carry on from the second he left.
class _PickUp extends StatelessWidget {
  const _PickUp({required this.resume, required this.player});

  final ResumeState resume;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final t = resume.track!;
    final total = t.duration;
    final left = total - resume.position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('PICK UP', style: BType.key.copyWith(color: BColor.brass)),
            const SizedBox(width: BSpace.md),
            const Expanded(child: Rule()),
            const SizedBox(width: BSpace.md),
            Text(
              '${clock(resume.position)} / ${clock(total)}',
              style: BType.monoSmall.copyWith(fontSize: 9.5),
            ),
          ],
        ),
        const SizedBox(height: BSpace.md),
        Text(t.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: BType.serifSmall.copyWith(fontSize: 26, height: 1.1)),
        const SizedBox(height: 2),
        Text(t.artistName.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BType.monoSmall),
        const SizedBox(height: BSpace.md),
        Row(
          children: [
            SizedBox(
              width: 148,
              child: PaperButton(
                label: left.inSeconds <= 2 ? 'Play again' : 'Resume',
                icon: Icons.play_arrow_rounded,
                onTap: () async {
                  HapticFeedback.selectionClick();
                  await player.play(resume.queue, resume.index);
                  if (left.inSeconds > 2) {
                    final f = resume.position.inMilliseconds /
                        (total.inMilliseconds == 0 ? 1 : total.inMilliseconds);
                    await player.seekFraction(f.clamp(0.0, 1.0));
                  }
                  if (context.mounted) openPlayer(context);
                },
              ),
            ),
            const SizedBox(width: BSpace.md),
            Pressable(
              haptic: false,
              onTap: () => LibraryScope.read(context).clearResume(),
              child: Text('FORGET',
                  style: BType.key.copyWith(
                    color: BColor.textMute,
                    decoration: TextDecoration.underline,
                    decorationColor: BColor.line,
                  )),
            ),
          ],
        ),
      ],
    );
  }
}

String clock(Duration d) {
  final total = d.inSeconds;
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
