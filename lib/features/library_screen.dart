import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/device/device_library.dart';
import '../core/downloads/downloads.dart';
import '../core/library/library_store.dart';
import '../core/settings.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/cover.dart';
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
                        BSpace.gutter, BSpace.gutter, BSpace.gutter, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Library', style: BType.display),
                        const SizedBox(height: 2),
                        Text('Kept on this device', style: BType.meta),
                      ],
                    ),
                  ),
                  const SizedBox(height: BSpace.gutter),
                  _QualityRow(settings: player.settings, player: player),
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
                  note: 'The heart on the player keeps a track here, and it stays '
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
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                  child: Pressable(
                    scale: 1,
                    onTap: () => openPlaylist(context, p.id),
                    child: Container(
                      height: 64,
                      padding: const EdgeInsets.symmetric(horizontal: BSpace.xs),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: BColor.accentSoft,
                              borderRadius: BorderRadius.circular(BRadius.sm),
                            ),
                            child: const Icon(Icons.queue_music_rounded,
                                size: 20, color: BColor.accent),
                          ),
                          const SizedBox(width: BSpace.gutter),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BType.bodyStrong.copyWith(fontSize: 15),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.tracks.isEmpty
                                      ? 'Empty'
                                      : '${p.tracks.length} ${p.tracks.length == 1 ? 'track' : 'tracks'}',
                                  style: BType.meta,
                                ),
                              ],
                            ),
                          ),
                          Pressable(
                            haptic: false,
                            onTap: p.tracks.isEmpty
                                ? null
                                : () => player.play(p.tracks, 0),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                p.tracks.isEmpty
                                    ? Icons.play_arrow_rounded
                                    : Icons.play_circle_fill_rounded,
                                size: 30,
                                color: p.tracks.isEmpty
                                    ? BColor.textFaint
                                    : BColor.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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

          // His own music, kept apart from the catalogues on purpose.
          const SliverToBoxAdapter(
            child: SectionMark(number: 'V', label: 'On this phone'),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xs)),
          SliverToBoxAdapter(
            child: ListenableBuilder(
              listenable: DeviceLibrary.instance,
              builder: (context, _) => _PhoneMusic(player: player),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        ],
      ),
    );
  }

  static String _when(DateTime at) {
    final d = DateTime.now().difference(at);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    if (d.inDays == 1) return 'yesterday';
    if (d.inDays < 7) return '${d.inDays} days ago';
    return '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
  }
}

/// The phone's own music: its own section, its own permission, its own rules.
class _PhoneMusic extends StatelessWidget {
  const _PhoneMusic({required this.player});
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final device = DeviceLibrary.instance;

    if (device.access == DeviceAccess.unsupported) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
        child: RuledEmpty(
          label: 'This phone',
          title: 'Phone music is only on Android.',
          note: 'The songs already on the phone can be played here in the app '
              'that runs on it.',
        ),
      );
    }

    if (device.access == DeviceAccess.granted && device.tracks.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                BSpace.gutter, 0, BSpace.gutter, BSpace.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${device.tracks.length} songs, played from where they are',
                    style: BType.meta,
                  ),
                ),
                Pressable(
                  haptic: false,
                  onTap: () => device.scan(),
                  child: Text('Rescan',
                      style: BType.label.copyWith(color: BColor.accent)),
                ),
              ],
            ),
          ),
          for (var i = 0; i < device.tracks.length; i++)
            Builder(builder: (context) {
              final t = device.tracks[i];
              final gone = device.isGone(t.id);
              return TrackRow(
                track: t,
                showArt: true,
                fromDevice: true,
                meta: gone ? 'not on this phone any more' : null,
                isCurrent: player.current?.id == t.id,
                isPlaying: player.playing,
                onTap: () {
                  if (gone) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${t.name} is no longer on this phone.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    device.scan();
                    return;
                  }
                  player.play(device.tracks, i);
                },
                onMore: () => showTrackMenu(context, t),
              );
            }),
        ],
      );
    }

    if (device.access == DeviceAccess.granted) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (device.scanning)
              Text('Reading the phone\'s music…', style: BType.meta)
            else
              RuledEmpty(
                label: 'This phone',
                title: 'No songs found on this phone.',
                note: device.error ?? 'The media index came back empty.',
                action: 'Look again',
                onAction: () => device.scan(),
              ),
          ],
        ),
      );
    }

    final blocked = device.access == DeviceAccess.blocked;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
      child: Container(
        padding: const EdgeInsets.all(BSpace.lg),
        decoration: BoxDecoration(
          color: BColor.surface,
          borderRadius: BorderRadius.circular(BRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Phone music', style: BType.title.copyWith(fontSize: 18)),
            const SizedBox(height: BSpace.xs),
            Text(
              blocked
                  ? 'Access is turned off for Bashraf. It can be turned back on '
                      'in the phone\'s settings, under Permissions.'
                  : 'The songs already on this phone can be played here, next to '
                      'the catalogue. Nothing is copied or converted: they play '
                      'from where they are.',
              style: BType.body.copyWith(color: BColor.textMute),
            ),
            const SizedBox(height: BSpace.md),
            SizedBox(
              width: 200,
              child: PaperButton(
                label: blocked ? 'Open settings' : 'Allow access',
                onTap: () => blocked ? device.openSettings() : device.askAndScan(),
              ),
            ),
          ],
        ),
      ),
    );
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
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter, vertical: 2),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: BSpace.xs),
          child: Row(
            children: [
              const Icon(Icons.graphic_eq_rounded, size: 18, color: BColor.textMute),
              const SizedBox(width: BSpace.gutter),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quality', style: BType.meta),
                    Text(settings.label,
                        style: BType.bodyStrong.copyWith(fontSize: 14)),
                  ],
                ),
              ),
              Text('Change',
                  style: BType.label.copyWith(color: BColor.accent)),
            ],
          ),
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
          color: BColor.inkRaised,
          borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.gutter),
                child: Text('How much data', style: BType.title),
              ),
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
                      ? const Icon(Icons.check_circle_rounded,
                          size: 20, color: BColor.accent)
                      : const Icon(Icons.circle_outlined, size: 20, color: BColor.textFaint),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: BType.bodyStrong.copyWith(
                              fontSize: 15.5,
                              color: selected ? BColor.accent : BColor.text)),
                      const SizedBox(height: 4),
                      Text(note, style: BType.caption.copyWith(height: 1.45)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.xs),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Cover(url: t.art(300), size: 48, radius: BRadius.sm),
            const SizedBox(width: BSpace.gutter),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pick up where you left off', style: BType.meta),
                  const SizedBox(height: 2),
                  Text(t.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BType.bodyStrong.copyWith(fontSize: 15.5)),
                  const SizedBox(height: 2),
                  Text(
                    '${t.artistName} · ${clock(resume.position)} / ${clock(total)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BType.meta,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: BSpace.gutter),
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
            const SizedBox(width: BSpace.gutter),
            Pressable(
              haptic: false,
              onTap: () => LibraryScope.read(context).clearResume(),
              child: Text('Forget',
                  style: BType.label.copyWith(color: BColor.textMute)),
            ),
          ],
        ),
      ],
      ),
    );
  }
}

String clock(Duration d) {
  final total = d.inSeconds;
  final m = total ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
