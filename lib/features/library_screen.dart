import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/downloads/downloads.dart';
import '../core/library/library_store.dart';
import '../core/settings.dart';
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
    final onDevice = player.downloads.tracksOnDevice;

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
                  const SizedBox(height: BSpace.md),
                  _QualityRow(settings: player.settings, player: player),
                  const SizedBox(height: BSpace.md),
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
                final dl = player.downloads.stateOf(t.id);
                return TrackRow(
                  track: t,
                  showArt: true,
                  onDevice: dl.status == DownloadStatus.done,
                  downloading: dl.status == DownloadStatus.running ? dl.fraction : null,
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
              label: 'On the device',
              trailing: onDevice.isEmpty ? null : '${onDevice.length}',
            ),
          ),
          if (onDevice.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                child: RuledEmpty(
                  label: 'Offline',
                  title: 'Nothing kept on the device.',
                  note: 'A track can be kept from its menu, and then it plays with '
                      'the network off. They are listed here with their size.',
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: onDevice.length,
              itemBuilder: (context, i) {
                final t = onDevice[i];
                final st = player.downloads.stateOf(t.id);
                return TrackRow(
                  track: t,
                  showArt: true,
                  onDevice: true,
                  meta: '${st.quality ?? ''} · ${(st.total / 1048576).toStringAsFixed(1)} MB',
                  isCurrent: player.current?.id == t.id,
                  isPlaying: player.playing,
                  onTap: () => player.play(onDevice, i),
                  onMore: () => showTrackMenu(context, t),
                );
              },
            ),

          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: SectionMark(
              number: 'IV',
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

/// One setting, one tap, and it says what it does to the stream and the files.
class _QualityRow extends StatelessWidget {
  const _QualityRow({required this.settings, required this.player});

  final Settings settings;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      haptic: false,
      scale: 0.995,
      onTap: () => _choose(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter, vertical: BSpace.sm),
        child: Row(
          children: [
            SizedBox(width: 74, child: Text('QUALITY', style: BType.key)),
            Expanded(
              child: Text(settings.label,
                  style: BType.monoSmall.copyWith(color: BColor.text, fontSize: 10.5)),
            ),
            Text('CHANGE',
                style: BType.key.copyWith(
                  color: BColor.textMute,
                  decoration: TextDecoration.underline,
                  decorationColor: BColor.line,
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _choose(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: BColor.ink,
          border: Border(top: BorderSide(color: BColor.brass, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.md),
                child: Text('HOW MUCH DATA',
                    style: BType.key.copyWith(color: BColor.brass, letterSpacing: 2)),
              ),
              const Rule(),
              _option(
                ctx,
                title: 'Best available',
                note: 'Lossless FLAC where the track has it, which is heavy on mobile data.',
                selected: settings.lossless,
                onTap: () {
                  player.setQuality(AudioQuality.best);
                  Navigator.of(ctx).pop();
                },
              ),
              _option(
                ctx,
                title: 'Save data',
                note: 'MP3 at 128 kbps. Smaller streams and smaller files on the device.',
                selected: !settings.lossless,
                onTap: () {
                  player.setQuality(AudioQuality.saver);
                  Navigator.of(ctx).pop();
                },
              ),
              const SizedBox(height: BSpace.sm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(BuildContext ctx,
      {required String title,
      required String note,
      required bool selected,
      required VoidCallback onTap}) {
    return Column(
      children: [
        Pressable(
          haptic: false,
          scale: 0.995,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 30,
                  child: selected
                      ? Align(
                          alignment: Alignment.topLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Transform.rotate(
                              angle: 0.785398,
                              child: Container(width: 6, height: 6, color: BColor.brass),
                            ),
                          ),
                        )
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: BType.serifSmall.copyWith(
                              fontSize: 21,
                              color: selected ? BColor.brass : BColor.text)),
                      const SizedBox(height: 4),
                      Text(note, style: BType.caption.copyWith(height: 1.45)),
                    ],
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
