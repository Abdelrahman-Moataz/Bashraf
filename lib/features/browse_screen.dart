import 'package:flutter/material.dart';

import '../core/api/audius.dart';
import '../core/api/jamendo.dart';
import '../core/api/models.dart';
import '../core/catalog.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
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

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final lead = data.popular.isNotEmpty ? data.popular.first : null;
    final width = MediaQuery.of(context).size.width;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The masthead. Set like a catalogue's title page.
                Padding(
                  padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BASHRAF',
                              style: BType.key.copyWith(
                                color: BColor.text,
                                fontSize: 13,
                                letterSpacing: 6,
                              ),
                            ),
                            const SizedBox(height: BSpace.sm),
                            Text(
                              'a catalogue of openly licensed music',
                              style: BType.monoSmall.copyWith(color: BColor.textMute),
                            ),
                          ],
                        ),
                      ),
                      Pressable(
                        onTap: onSearch,
                        child: const Padding(
                          padding: EdgeInsets.all(BSpace.sm),
                          child: Icon(Icons.search_rounded, size: 22, color: BColor.text),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: BSpace.md),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
                  child: Rule(),
                ),
              ],
            ),
          ),
        ),

        if (lead != null) ...[
          const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
          SliverToBoxAdapter(
            child: Pressable(
              scale: 0.995,
              onTap: () => openAlbum(context, lead.albumId),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full bleed. The art is the page, not a card on it.
                  SizedBox(
                    width: width,
                    height: width,
                    child: Image.network(
                      lead.art(600),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(color: BColor.surfaceHigh),
                    ),
                  ),
                  const Rule(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('I', style: TextStyle(
                              fontFamily: 'PlexMono', fontSize: 10, letterSpacing: 1.3,
                              fontWeight: FontWeight.w500, color: BColor.brass)),
                            const SizedBox(width: BSpace.md),
                            Text('LEAD', style: BType.keyBright),
                            const SizedBox(width: BSpace.md),
                            Text(lead.albumName.toUpperCase(),
                                style: BType.key, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                        const SizedBox(height: BSpace.md),
                        Text(
                          lead.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: BType.serif.copyWith(fontSize: 40, height: 1.0),
                        ),
                        const SizedBox(height: BSpace.sm),
                        Text(lead.artistName.toUpperCase(),
                            style: BType.monoSmall.copyWith(color: BColor.textSoft)),
                        const SizedBox(height: BSpace.lg),
                        SizedBox(
                          width: 148,
                          child: PaperButton(
                            label: 'Play',
                            icon: Icons.play_arrow_rounded,
                            onTap: () => player.play(data.popular, 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.giant)),

        // Genres as a numbered index, the way a record shop lists its shelves.
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionMark(number: 'II', label: 'Genres'),
              const SizedBox(height: BSpace.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                child: Column(
                  children: [
                    for (var row = 0; row < kGenres.length; row += 2) ...[
                      Row(
                        children: [
                          Expanded(child: _IndexEntry(tag: kGenres[row], number: row + 1)),
                          const SizedBox(width: BSpace.xxl),
                          Expanded(
                            child: row + 1 < kGenres.length
                                ? _IndexEntry(tag: kGenres[row + 1], number: row + 2)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      const SizedBox(height: BSpace.md),
                      const Rule(),
                      const SizedBox(height: BSpace.md),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.giant)),

        // Moods read as a line of words, not a row of pills.
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionMark(number: 'III', label: 'Moods'),
              const SizedBox(height: BSpace.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                child: Wrap(
                  spacing: BSpace.lg,
                  runSpacing: BSpace.md,
                  children: [
                    for (final m in kMoods)
                      LinkWord(
                        label: m.label,
                        onTap: () => openTag(context, m, isMood: true),
                        style: BType.serifSmall.copyWith(fontSize: 25),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
        // The Arabic shelf lives on Audius; this is the way in to it.
        SliverToBoxAdapter(
          child: Semantics(
            container: true,
            button: true,
            label: 'Arabic shelf on Audius',
            child: Pressable(
              onTap: () => openAudiusShelf(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  BSpace.gutter, BSpace.md, BSpace.gutter, BSpace.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('IV  ARABIC',
                            style: BType.key.copyWith(color: BColor.brass)),
                        const SizedBox(height: BSpace.xs),
                        Text(
                          data.arabicArtists > 0
                              ? '${data.arabicArtists} ARTISTS · ON AUDIUS · OML'
                              : 'ON AUDIUS · ARTIST-UPLOADED · OML',
                          style: BType.monoSmall
                              .copyWith(color: BColor.textSoft),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_outward_rounded,
                      size: 15, color: BColor.textMute),
                ],
              ),
            ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.giant)),
        SliverToBoxAdapter(child: _NewShelf(albums: data.fresh)),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.giant)),
        SliverToBoxAdapter(child: _ArtistIndex(artists: data.artists)),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.giant)),

        SliverToBoxAdapter(
          child: SectionMark(
            number: 'VII',
            label: 'Popular now',
            trailing: 'Shuffle',
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: BSpace.sm)),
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

/// One line of the genre index: number, name, arrow.
class _IndexEntry extends StatelessWidget {
  const _IndexEntry({required this.tag, required this.number});
  final Tag tag;
  final int number;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => openTag(context, tag, isMood: false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: BSpace.sm),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(number.toString().padLeft(2, '0'), style: BType.index),
            ),
            Expanded(
              child: Text(
                tag.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BType.serifSmall.copyWith(fontSize: 21, color: BColor.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewShelf extends StatelessWidget {
  const _NewShelf({required this.albums});
  final List<Album> albums;

  @override
  Widget build(BuildContext context) {
    if (albums.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionMark(number: 'V', label: 'New on Jamendo'),
        const SizedBox(height: BSpace.lg),
        SizedBox(
          height: 246,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
            itemCount: albums.length,
            separatorBuilder: (_, __) => const SizedBox(width: BSpace.lg),
            itemBuilder: (context, i) => Plate(
              url: albums[i].art(400),
              size: 168,
              title: albums[i].name,
              meta: albums[i].artistName,
              onTap: () => openAlbum(context, albums[i].id),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArtistIndex extends StatelessWidget {
  const _ArtistIndex({required this.artists});
  final List<Artist> artists;

  @override
  Widget build(BuildContext context) {
    if (artists.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionMark(number: 'VI', label: 'Artists'),
        const SizedBox(height: BSpace.sm),
        for (final a in artists)
          Column(
            children: [
              Pressable(
                onTap: () => openArtist(context, a.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: BSpace.gutter, vertical: BSpace.md),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text('—', style: BType.index.copyWith(color: BColor.textFaint)),
                      ),
                      Expanded(
                        child: Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BType.bodyStrong.copyWith(fontSize: 15),
                        ),
                      ),
                      const Icon(Icons.arrow_outward_rounded, size: 13, color: BColor.textFaint),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: BSpace.gutter),
                child: Rule(),
              ),
            ],
          ),
      ],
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
        padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('BASHRAF',
                style: BType.key.copyWith(color: BColor.text, fontSize: 13, letterSpacing: 6)),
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
