import 'package:flutter/material.dart';

import '../core/api/audius.dart';
import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/mini_player.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

/// An artist on the Audius shelf. Same printed page as a Jamendo artist, with
/// the OML line where the licence would be, because the shelf is part of the
/// app rather than a second app bolted on.
class AudiusArtistScreen extends StatefulWidget {
  const AudiusArtistScreen({super.key, required this.artistId});
  final String artistId;

  @override
  State<AudiusArtistScreen> createState() => _AudiusArtistScreenState();
}

class _AudiusArtistScreenState extends State<AudiusArtistScreen> {
  late Future<_AudiusArtistData> _future = _load();

  Future<_AudiusArtistData> _load() async {
    final api = Audius.instance;
    final results = await Future.wait([
      api.artist(widget.artistId),
      api.artistTracks(widget.artistId),
    ]);
    return _AudiusArtistData(
      artist: results[0] as AudiusArtist?,
      tracks: results[1] as List<Track>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<_AudiusArtistData>(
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
                        child: Icon(Icons.arrow_back_rounded,
                            size: 20, color: BColor.text),
                      ),
                    ),
                    const SizedBox(height: BSpace.lg),
                    RuledEmpty(
                      label: 'Audius artist',
                      title: 'That did not load.',
                      note: snap.hasError
                          ? '${snap.error}'
                          : 'Nothing published under this name yet.',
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

class _AudiusArtistData {
  _AudiusArtistData({required this.artist, required this.tracks});
  final AudiusArtist? artist;
  final List<Track> tracks;
}

class _Body extends StatelessWidget {
  const _Body({required this.data});
  final _AudiusArtistData data;

  @override
  Widget build(BuildContext context) {
    final artist = data.artist;
    final tracks = data.tracks;
    final player = PlayerScope.of(context);
    final name = artist?.name ?? tracks.first.artistName;
    final picture = artist?.picture ?? tracks.first.art(600);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      BSpace.gutter, BSpace.sm, BSpace.gutter, 0),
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
                        child: const Icon(Icons.arrow_back_rounded,
                            size: 20, color: BColor.text),
                      ),
                    ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Artist', style: BType.key.copyWith(color: BColor.accent)),
                          const SizedBox(width: BSpace.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: BColor.accentSoft,
                              borderRadius: BorderRadius.circular(BRadius.full),
                            ),
                            child: Text('Audius · OML',
                                style: BType.meta.copyWith(color: BColor.accent)),
                          ),
                        ],
                      ),
                      const SizedBox(height: BSpace.md),
                      if (picture.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(BRadius.full),
                          child: SizedBox(
                            width: 104,
                            height: 104,
                            child: Image.network(
                              picture,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const ColoredBox(color: BColor.surfaceHigh),
                            ),
                          ),
                        ),
                      const SizedBox(height: BSpace.lg),
                      Text(name, style: BType.display.copyWith(fontSize: 32)),
                      if (artist != null) ...[
                        const SizedBox(height: 4),
                        Text('@${artist.handle}', style: BType.meta),
                        const SizedBox(height: 2),
                        Text(
                          '${artist.trackCount} tracks · ${artist.followers} followers',
                          style: BType.meta,
                        ),
                      ],
                      const SizedBox(height: BSpace.lg),
                      PaperButton(
                        label: 'Play all',
                        icon: Icons.play_arrow_rounded,
                        onTap: () => player.play(tracks, 0),
                      ),
                      if (artist != null && artist.bio.isNotEmpty) ...[
                        const SizedBox(height: BSpace.lg),
                        Text(
                          artist.bio,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: BType.body.copyWith(
                              color: BColor.textSoft, height: 1.5),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: BSpace.xxl),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: tracks.length,
          itemBuilder: (context, i) {
            final t = tracks[i];
            return TrackRow(
              track: t,
              number: i + 1,
              showArt: false,
              isCurrent: player.current?.id == t.id,
              isPlaying: player.playing,
              onTap: () => player.play(tracks, i),
              onMore: () => showTrackMenu(context, t),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.huge)),
      ],
    );
  }
}
