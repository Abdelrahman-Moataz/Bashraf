import 'package:flutter/material.dart';

import '../core/api/jamendo.dart';
import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/mini_player.dart';
import '../ui/catalogue.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

class ArtistScreen extends StatefulWidget {
  const ArtistScreen({super.key, required this.artistId});
  final String artistId;

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  late Future<_ArtistData> _future = _load();

  Future<_ArtistData> _load() async {
    final api = Jamendo.instance;
    final results = await Future.wait([
      api.artist(widget.artistId),
      api.tracks(artistId: widget.artistId, limit: 30, order: 'popularity_month'),
      api.albums(artistId: widget.artistId, limit: 12, order: 'releasedate_desc'),
    ]);
    return _ArtistData(
      artist: results[0] as Artist?,
      tracks: results[1] as List<Track>,
      albums: results[2] as List<Album>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<_ArtistData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SkeletonPage(plate: false, rows: 8);
          }
          final data = snap.data;
          if (snap.hasError || data == null || data.tracks.isEmpty) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(BSpace.xxl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                    const SizedBox(height: BSpace.lg),
                    RuledEmpty(
                      label: 'Artist',
                      title: 'That did not load.',
                      note: snap.hasError ? '${snap.error}' : 'Nothing here yet.',
                    ),
                  ],
                ),
              ),
            );
          }
          return _Body(data: data);
        },
      ),
    );
  }
}

class _ArtistData {
  _ArtistData({required this.artist, required this.tracks, required this.albums});
  final Artist? artist;
  final List<Track> tracks;
  final List<Album> albums;
}

class _Body extends StatelessWidget {
  const _Body({required this.data});
  final _ArtistData data;

  @override
  Widget build(BuildContext context) {
    final artist = data.artist;
    final name = artist?.name ?? data.tracks.first.artistName;
    final image = artist?.image ?? data.tracks.first.art(600);
    final player = PlayerScope.of(context);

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
                  padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (image.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(BRadius.full),
                          child: SizedBox(
                            width: 104,
                            height: 104,
                            child: Image.network(image, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const ColoredBox(color: BColor.surfaceHigh)),
                          ),
                        ),
                      const SizedBox(height: BSpace.lg),
                      Text('Artist', style: BType.key.copyWith(color: BColor.accent)),
                      const SizedBox(height: BSpace.xs),
                      Text(
                        name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: BType.display.copyWith(fontSize: 32),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${data.tracks.length} tracks · ${data.albums.length} albums · Jamendo',
                        style: BType.meta,
                      ),
                      const SizedBox(height: BSpace.lg),
                      SizedBox(
                        width: 148,
                        child: PaperButton(
                          label: 'Play',
                          icon: Icons.play_arrow_rounded,
                          onTap: () => player.play(data.tracks, 0),
                        ),
                      ),
                      const SizedBox(height: BSpace.lg),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (data.albums.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SectionMark(number: 'I', label: 'Albums')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 218,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                itemCount: data.albums.length,
                separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                itemBuilder: (context, i) => Plate(
                  url: data.albums[i].art(400),
                  size: 140,
                  title: data.albums[i].name,
                  meta: data.albums[i].year,
                  onTap: () => openAlbum(context, data.albums[i].id),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxxl)),
        ],
        const SliverToBoxAdapter(child: SectionMark(number: 'II', label: 'Tracks')),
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
