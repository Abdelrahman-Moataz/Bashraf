import 'package:flutter/material.dart';

import '../core/api/audius.dart';
import '../core/api/jamendo.dart';
import '../core/api/models.dart';
import '../core/catalog.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/cover.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.onSearch});
  final VoidCallback onSearch;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late Future<_BrowseData> _future = _load();

  Future<_BrowseData> _load() async {
    final api = Jamendo.instance;
    // The Arabic shelf's count is fetched alongside the rest, and its failure
    // is not the page's failure: the entry still leads somewhere.
    final arabicFuture = Audius.instance
        .artistsFromTracks('عربي', limit: 20)
        .then((a) => a.length)
        .catchError((Object _) => 0);
    final results = await Future.wait([
      api.tracks(limit: 12, order: 'popularity_month'),
      api.albums(limit: 12, order: 'releasedate_desc'),
      api.artists(limit: 10, order: 'popularity_month'),
    ]);
    return _BrowseData(
      popular: results[0] as List<Track>,
      fresh: results[1] as List<Album>,
      artists: results[2] as List<Artist>,
      arabicArtists: await arabicFuture,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColor.ink,
      body: FutureBuilder<_BrowseData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SkeletonPage(plate: true, rows: 6);
          }
          if (snap.hasError) {
            return _Error(
              message: '${snap.error}',
              onRetry: () => setState(() => _future = _load()),
            );
          }
          return _Content(data: snap.data!, onSearch: widget.onSearch);
        },
      ),
    );
  }
}

class _BrowseData {
  _BrowseData({
    required this.popular,
    required this.fresh,
    required this.artists,
    this.arabicArtists = 0,
  });
  final List<Track> popular;
  final List<Album> fresh;
  final List<Artist> artists;

  /// How many artists the Arabic shelf actually has behind it, so the entry on
  /// this page says something rather than pointing at a heading.
  final int arabicArtists;
}

class _Content extends StatelessWidget {
  const _Content({required this.data, required this.onSearch});

  final _BrowseData data;
  final VoidCallback onSearch;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  BSpace.gutter, BSpace.sm, BSpace.gutter, BSpace.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting, style: BType.meta),
                        const SizedBox(height: 2),
                        Text('Bashraf', style: BType.display.copyWith(fontSize: 24)),
                      ],
                    ),
                  ),
                  Semantics(
                    container: true,
                    button: true,
                    label: 'Search',
                    excludeSemantics: true,
                    child: Pressable(
                      onTap: onSearch,
                      child: SizedBox(
                        width: BSize.tap,
                        height: BSize.tap,
                        child: const Icon(Icons.search_rounded, size: 26, color: BColor.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (data.popular.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.sm)),
          SliverToBoxAdapter(
            child: _Row(
              title: 'Popular now',
              child: SizedBox(
                height: 208,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                  itemCount: data.popular.length,
                  separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                  itemBuilder: (context, i) {
                    final t = data.popular[i];
                    return _TrackCard(
                      track: t,
                      isCurrent: player.current?.id == t.id,
                      onTap: () => player.play(data.popular, i),
                    );
                  },
                ),
              ),
            ),
          ),
        ],

        if (data.fresh.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: _Row(
              title: 'New on Jamendo',
              child: SizedBox(
                height: 212,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                  itemCount: data.fresh.length,
                  separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                  itemBuilder: (context, i) => Plate(
                    url: data.fresh[i].art(400),
                    size: 148,
                    title: data.fresh[i].name,
                    meta: data.fresh[i].artistName,
                    onTap: () => openAlbum(context, data.fresh[i].id),
                  ),
                ),
              ),
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),

        // Live radio: its own page, because a station is a stream and not a
        // track you can keep.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
            child: Semantics(
              container: true,
              button: true,
              label: 'Live radio',
              child: Pressable(
                onTap: () => openRadio(context),
                child: Container(
                  padding: const EdgeInsets.all(BSpace.md),
                  decoration: BoxDecoration(
                    color: BColor.surface,
                    borderRadius: BorderRadius.circular(BRadius.sm),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: BColor.accentSoft,
                          borderRadius: BorderRadius.circular(BRadius.xs),
                        ),
                        child: const Icon(Icons.podcasts_rounded,
                            size: 24, color: BColor.accent),
                      ),
                      const SizedBox(width: BSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Live radio', style: BType.bodyStrong.copyWith(fontSize: 15.5)),
                            const SizedBox(height: 2),
                            Text('Arabic stations, playing live', style: BType.meta),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 24, color: BColor.textMute),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        SliverToBoxAdapter(
          child: _Row(
            title: 'Genres',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = (c.maxWidth - BSpace.md) / 2;
                  return Wrap(
                    spacing: BSpace.md,
                    runSpacing: BSpace.md,
                    children: [
                      for (var i = 0; i < kGenres.length; i++)
                        _GenreTile(
                          label: kGenres[i].label,
                          width: w,
                          index: i,
                          onTap: () => openTag(context, kGenres[i], isMood: false),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        SliverToBoxAdapter(
          child: _Row(
            title: 'Moods',
            child: SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                itemCount: kMoods.length,
                separatorBuilder: (_, __) => const SizedBox(width: BSpace.sm),
                itemBuilder: (context, i) => Center(
                  child: LinkWord(
                    label: kMoods[i].label,
                    onTap: () => openTag(context, kMoods[i], isMood: true),
                    style: BType.label.copyWith(fontSize: 14),
                  ),
                ),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),

        // The Arabic shelf lives on Audius; this is the way in to it.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
            child: Semantics(
              container: true,
              button: true,
              label: 'Arabic shelf on Audius',
              child: Pressable(
                onTap: () => openAudiusShelf(context),
                child: Container(
                  padding: const EdgeInsets.all(BSpace.md),
                  decoration: BoxDecoration(
                    color: BColor.surface,
                    borderRadius: BorderRadius.circular(BRadius.sm),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: BColor.accent,
                          borderRadius: BorderRadius.circular(BRadius.xs),
                        ),
                        child: const Icon(Icons.language_rounded,
                            size: 24, color: Colors.black),
                      ),
                      const SizedBox(width: BSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Arabic', style: BType.bodyStrong.copyWith(fontSize: 15.5)),
                            const SizedBox(height: 2),
                            Text(
                              data.arabicArtists > 0
                                  ? '${data.arabicArtists} artists on Audius'
                                  : 'On Audius, artist uploaded',
                              style: BType.meta,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 24, color: BColor.textMute),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        if (data.artists.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: _Row(
              title: 'Artists',
              child: SizedBox(
                height: 172,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                  itemCount: data.artists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                  itemBuilder: (context, i) => _ArtistCard(
                    artist: data.artists[i],
                    onTap: () => openArtist(context, data.artists[i].id),
                  ),
                ),
              ),
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        const SliverToBoxAdapter(child: SectionMark(number: 'VIII', label: 'All tracks')),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xs)),
        SliverList.builder(
          itemCount: data.popular.length,
          itemBuilder: (context, i) {
            final t = data.popular[i];
            return TrackRow(
              track: t,
              number: i + 1,
              isCurrent: player.current?.id == t.id,
              isPlaying: player.playing,
              onTap: () => player.play(data.popular, i),
              onMore: () => showTrackMenu(context, t),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.huge)),
      ],
    );
  }
}

/// A heading and whatever sits under it: the home page is a stack of these.
class _Row extends StatelessWidget {
  const _Row({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(BSpace.gutter, 0, BSpace.gutter, BSpace.md),
          child: Text(title, style: BType.title),
        ),
        child,
      ],
    );
  }
}

/// A track as a card: the art, the name, the artist. Tapping it plays it.
class _TrackCard extends StatelessWidget {
  const _TrackCard({required this.track, required this.onTap, this.isCurrent = false});
  final Track track;
  final VoidCallback onTap;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: '${track.name}, ${track.artistName}',
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          width: 148,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Cover(url: track.art(400), size: 148, radius: BRadius.sm, border: false),
              const SizedBox(height: BSpace.sm),
              Text(
                track.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BType.bodyStrong.copyWith(
                  fontSize: 14.5,
                  color: isCurrent ? BColor.accent : BColor.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(track.artistName,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: BType.meta),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArtistCard extends StatelessWidget {
  const _ArtistCard({required this.artist, required this.onTap});
  final Artist artist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Artist ${artist.name}',
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          width: 132,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Cover(url: artist.art(300), size: 132, radius: BRadius.full, border: false),
              const SizedBox(height: BSpace.sm),
              Text(
                artist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: BType.bodyStrong.copyWith(fontSize: 14.5),
              ),
              const SizedBox(height: 2),
              Text('Artist', style: BType.meta),
            ],
          ),
        ),
      ),
    );
  }
}

/// A genre as a coloured tile, the way a browse page shows its categories.
class _GenreTile extends StatelessWidget {
  const _GenreTile({
    required this.label,
    required this.width,
    required this.index,
    required this.onTap,
  });

  final String label;
  final double width;
  final int index;
  final VoidCallback onTap;

  static const _tints = [
    Color(0xFF8E2B4E),
    Color(0xFF1F6B4F),
    Color(0xFF3F3B8E),
    Color(0xFF8E5A1F),
    Color(0xFF2B5A8E),
    Color(0xFF6B2B6B),
    Color(0xFF2F6B2F),
    Color(0xFF7A2F2F),
    Color(0xFF2F5C6B),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Genre $label',
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: width,
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: _tints[index % _tints.length],
            borderRadius: BorderRadius.circular(BRadius.sm),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BType.bodyStrong.copyWith(fontSize: 15),
          ),
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bashraf', style: BType.display.copyWith(fontSize: 24)),
            const Spacer(),
            RuledEmpty(
              label: 'The catalogue',
              title: 'The catalogue did not answer.',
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
