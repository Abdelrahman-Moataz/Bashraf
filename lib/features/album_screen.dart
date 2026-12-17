import 'package:flutter/material.dart';

import '../core/api/jamendo.dart';
import '../core/api/models.dart';
import '../core/art/palette.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/format.dart';
import '../ui/mini_player.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key, required this.albumId});
  final String albumId;

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  late Future<_AlbumData> _future = _load();

  Future<_AlbumData> _load() async {
    final api = Jamendo.instance;
    final results = await Future.wait([
      api.album(widget.albumId),
      api.tracks(albumId: widget.albumId, limit: 50, order: 'track_position'),
    ]);
    final album = results[0] as Album?;
    final tracks = results[1] as List<Track>;
    final palette = album == null
        ? ArtPalette.fallback
        : await ArtPalette.of(album.art(600));
    return _AlbumData(album: album, tracks: tracks, palette: palette);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<_AlbumData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SkeletonPage(plate: true, rows: 7);
          }
          if (snap.hasError || snap.data?.album == null) {
            return _Failure(
              message: snap.hasError ? '${snap.error}' : 'This album is not on Jamendo.',
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final data = snap.data!;
          return _Body(data: data);
        },
      ),
    );
  }
}

class _AlbumData {
  _AlbumData({required this.album, required this.tracks, required this.palette});
  final Album? album;
  final List<Track> tracks;
  final ArtPalette palette;
}

class _Body extends StatelessWidget {
  const _Body({required this.data});
  final _AlbumData data;

  @override
  Widget build(BuildContext context) {
    final album = data.album!;
    final player = PlayerScope.of(context);
    final total = data.tracks.fold(Duration.zero, (a, t) => a + t.duration);
    final width = MediaQuery.of(context).size.width;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.sm, BSpace.gutter, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      container: true,
                      button: true,
                      label: 'Back',
                      excludeSemantics: true,
                      child: Pressable(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: BSize.tap,
                        height: BSize.tap,
                        decoration: const BoxDecoration(
                          color: BColor.surface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back_rounded, size: 20, color: BColor.text),
                      ),
                    ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(BRadius.xl),
                    child: SizedBox(
                      width: width - BSpace.gutter * 2,
                      height: width - BSpace.gutter * 2,
                      child: Image.network(
                        album.art(600),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(color: BColor.surfaceHigh),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Album', style: BType.key.copyWith(color: BColor.accent)),
                      const SizedBox(height: BSpace.xs),
                      Text(
                        album.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: BType.display.copyWith(fontSize: 30),
                      ),
                      const SizedBox(height: 4),
                      Pressable(
                        onTap: () => openArtist(context, album.artistId),
                        child: Text(
                          album.artistName,
                          style: BType.body.copyWith(color: BColor.accent),
                        ),
                      ),
                      const SizedBox(height: BSpace.sm),
                      Text(
                        [
                          if (album.year.isNotEmpty) album.year,
                          '${data.tracks.length} tracks',
                          longLength(total),
                        ].join('  ·  '),
                        style: BType.meta,
                      ),
                      const SizedBox(height: BSpace.lg),
                      Row(
                        children: [
                          SizedBox(
                            width: 148,
                            child: PaperButton(
                              label: 'Play',
                              icon: Icons.play_arrow_rounded,
                              onTap: () => player.play(data.tracks, 0),
                            ),
                          ),
                          const SizedBox(width: BSpace.md),
                          PaperButton(
                            label: 'Shuffle',
                            filled: false,
                            onTap: () {
                              final shuffled = List<Track>.from(data.tracks)..shuffle();
                              player.play(shuffled, 0);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: BSpace.lg),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: data.tracks.length,
          itemBuilder: (context, i) {
            final t = data.tracks[i];
            return TrackRow(
              track: t,
              number: i + 1,
              isCurrent: player.current?.id == t.id,
              isPlaying: player.playing,
              onTap: () => player.play(data.tracks, i),
              onMore: () => showTrackMenu(context, t),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.huge)),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BSpace.md, BSpace.sm, BSpace.xxl, BSpace.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Pressable(
              haptic: false,
              onTap: () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.all(BSpace.md),
                child: Icon(Icons.arrow_back_rounded, size: 20, color: BColor.text),
              ),
            ),
            const Spacer(),
            RuledEmpty(
              label: 'Album',
              title: 'That did not load.',
              note: message,
              action: 'Try again',
              onAction: onRetry,
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }
}
