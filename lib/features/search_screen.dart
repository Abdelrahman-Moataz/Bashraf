import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api/jamendo.dart';
import '../core/api/audius.dart';
import '../core/api/models.dart';
import '../core/catalog.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/device/device_library.dart';
import '../core/player/controller.dart';
import '../ui/catalogue.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import '../ui/track_row.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.initialQuery);
  final FocusNode _focus = FocusNode();
  Timer? _debounce;

  String _query = '';
  bool _loading = false;
  // Every query gets a number. A reply that arrives for an older number is
  // dropped, so a slow answer to a half-typed word can never overwrite the
  // results for the word he is actually on.
  int _gen = 0;
  String? _error;
  List<Track> _tracks = const [];
  List<Album> _albums = const [];
  List<Artist> _artists = const [];
  AudiusResults _audius = AudiusResults.empty;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    if (_query.trim().isNotEmpty) _run(_query);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    setState(() => _query = v);
    if (v.trim().isEmpty) {
      setState(() {
        _tracks = const [];
        _albums = const [];
        _artists = const [];
        _audius = AudiusResults.empty;
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 180), () => _run(v));
  }

  Future<void> _run(String q) async {
    final term = q.trim();
    if (term.isEmpty) return;
    final myGen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    // The second shelf answers separately, so a failure in either catalogue
    // still leaves the other one's results on screen.
    final audiusFuture = Audius.instance
        .search(term, limit: 20)
        .catchError((Object _) => AudiusResults.empty);

    try {
      final api = Jamendo.instance;
      final results = await Future.wait([
        api.tracks(search: term, limit: 20, order: 'popularity_month'),
        api.albums(search: term, limit: 12),
        api.artists(search: term, limit: 8),
      ]);
      final aud = await audiusFuture;
      if (!mounted || myGen != _gen) return;
      setState(() {
        _tracks = results[0] as List<Track>;
        _albums = results[1] as List<Album>;
        _artists = results[2] as List<Artist>;
        _audius = aud;
        _loading = false;
      });
    } catch (e) {
      final aud = await audiusFuture;
      if (!mounted || myGen != _gen) return;
      setState(() {
        _error = '$e';
        _audius = aud;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final hasQuery = _query.trim().isNotEmpty;
    final q = _query.trim().toLowerCase();
    // His own songs answer the same search, from the phone's index rather than
    // from a network, and they are always shown as their own group.
    final device = DeviceLibrary.instance;
    final _device = q.isEmpty
        ? const <Track>[]
        : device.tracks
            .where((t) =>
                t.name.toLowerCase().contains(q) ||
                t.artistName.toLowerCase().contains(q) ||
                t.albumName.toLowerCase().contains(q))
            .toList();
    final empty = !_loading &&
        _tracks.isEmpty &&
        _albums.isEmpty &&
        _artists.isEmpty &&
        _audius.tracks.isEmpty &&
        _device.isEmpty;

    return Scaffold(
      backgroundColor: BColor.ink,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Search', style: BType.display),
                    const SizedBox(height: BSpace.md),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: BColor.surface,
                        borderRadius: BorderRadius.circular(BRadius.full),
                        border: Border.all(
                            color: _focus.hasFocus ? BColor.accent : Colors.transparent),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: BSpace.lg),
                          const Icon(Icons.search_rounded, size: 20, color: BColor.textMute),
                          const SizedBox(width: BSpace.md),
                          Expanded(
                            child: TextField(
                              controller: _text,
                              focusNode: _focus,
                              onChanged: _onChanged,
                              onSubmitted: _run,
                              textInputAction: TextInputAction.search,
                              style: BType.body.copyWith(color: BColor.text, fontSize: 15),
                              cursorColor: BColor.accent,
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: 'Tracks, albums, artists',
                                hintStyle: BType.body.copyWith(color: BColor.textMute),
                              ),
                            ),
                          ),
                          if (hasQuery)
                            Pressable(
                              haptic: false,
                              onTap: () {
                                _text.clear();
                                _onChanged('');
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: BSpace.md),
                                child: Icon(Icons.close_rounded, size: 18, color: BColor.textMute),
                              ),
                            ),
                          const SizedBox(width: BSpace.sm),
                        ],
                      ),
                    ),
                    // While an answer is on its way the results he can see stay
                    // where they are, and this hairline says the page is working.
                    SizedBox(
                      height: 1,
                      child: AnimatedOpacity(
                        duration: Motion.fast,
                        opacity: _loading ? 1 : 0,
                        child: const ColoredBox(color: BColor.accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!hasQuery) ..._suggestions(context),

            // Loading is the page's own shape, drawn from rules.
            if (hasQuery &&
                _loading &&
                _tracks.isEmpty &&
                _albums.isEmpty &&
                _artists.isEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              SliverList.builder(
                itemCount: 7,
                itemBuilder: (_, __) => const SkeletonRow(art: true, index: false),
              ),
            ],

            if (hasQuery && _error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      BSpace.gutter, BSpace.xxl, BSpace.gutter, BSpace.xl),
                  child: RuledEmpty(
                    label: 'The catalogue',
                    title: 'The search did not go through.',
                    note: _error!,
                    action: 'Try again',
                    onAction: () => _run(_query),
                  ),
                ),
              ),

            if (hasQuery && !_loading && empty && _error == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      BSpace.gutter, BSpace.xxl, BSpace.gutter, BSpace.xl),
                  child: RuledEmpty(
                    label: 'Nothing found',
                    title: 'Nothing for "${_query.trim()}"',
                    note: 'Try an artist name, an album, or a single word.',
                  ),
                ),
              ),

            if (_device.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              const SliverToBoxAdapter(
                child: SectionMark(number: '0', label: 'On this phone'),
              ),
              SliverList.builder(
                itemCount: _device.length,
                itemBuilder: (context, i) {
                  final t = _device[i];
                  return TrackRow(
                    track: t,
                    showArt: true,
                    fromDevice: true,
                    isCurrent: player.current?.id == t.id,
                    isPlaying: player.playing,
                    onTap: () => player.play(_device, i),
                    onMore: () => showTrackMenu(context, t),
                  );
                },
              ),
            ],

            if (_artists.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              const SliverToBoxAdapter(child: SectionMark(number: 'I', label: 'Artists')),
              SliverList.builder(
                itemCount: _artists.length,
                itemBuilder: (context, i) {
                  final a = _artists[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: BSpace.md),
                    child: Pressable(
                      onTap: () => openArtist(context, a.id),
                      child: Container(
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: BSpace.xs),
                        child: Row(
                          children: [
                            _ArtistThumb(artist: a),
                            const SizedBox(width: BSpace.md),
                            Expanded(
                              child: Text(a.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BType.bodyStrong.copyWith(fontSize: 15)),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                size: 20, color: BColor.textMute),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],

            if (_albums.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              const SliverToBoxAdapter(child: SectionMark(number: 'II', label: 'Albums')),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 230,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                    itemCount: _albums.length,
                    separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                    itemBuilder: (context, i) {
                      final a = _albums[i];
                      return Plate(
                        url: a.art(400),
                        size: 150,
                        title: a.name,
                        meta: a.artistName,
                        onTap: () => openAlbum(context, a.id),
                      );
                    },
                  ),
                ),
              ),
            ],

            if (_tracks.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              const SliverToBoxAdapter(child: SectionMark(number: 'III', label: 'Tracks')),
              SliverList.builder(
                itemCount: _tracks.length,
                itemBuilder: (context, i) {
                  final t = _tracks[i];
                  return TrackRow(
                    track: t,
                    showArt: true,
                    isCurrent: player.current?.id == t.id,
                    isPlaying: player.playing,
                    onTap: () => player.play(_tracks, i),
                    onMore: () => showTrackMenu(context, t),
                  );
                },
              ),
            ],
            if (_audius.tracks.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxl)),
              const SliverToBoxAdapter(
                  child: SectionMark(number: 'IV', label: 'Audius')),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      BSpace.gutter, 0, BSpace.gutter, BSpace.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Artist uploaded · OML',
                          style: BType.meta,
                        ),
                      ),
                      // The filter, in plain numbers, so it is visible rather
                      // than assumed.
                      if (_audius.dropped > 0)
                        Text(
                          '${_audius.dropped} of ${_audius.seen} hidden as re-uploads',
                          style: BType.meta.copyWith(color: BColor.accent),
                        ),
                    ],
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: _audius.tracks.length,
                itemBuilder: (context, i) {
                  final t = _audius.tracks[i];
                  return TrackRow(
                    track: t,
                    showArt: true,
                    isCurrent: player.current?.id == t.id,
                    isPlaying: player.playing,
                    onTap: () => player.play(_audius.tracks, i),
                    onMore: () => showTrackMenu(context, t),
                  );
                },
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: BSpace.huge)),
          ],
        ),
      ),
    );
  }

  List<Widget> _suggestions(BuildContext context) {
    return [
      const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxxl)),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
          child: Text('Try a mood', style: BType.title),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: BSpace.md)),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
          child: Wrap(
            spacing: BSpace.sm,
            runSpacing: BSpace.sm,
            children: kMoods.take(8).map((m) {
              return LinkWord(
                label: m.label,
                color: BColor.accent,
                style: BType.label.copyWith(fontSize: 14),
                onTap: () {
                  _text.text = m.label;
                  _focus.unfocus();
                  setState(() => _query = m.label);
                  _run(m.label);
                },
              );
            }).toList(),
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: BSpace.xxxl)),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
          child: Text('Or a genre', style: BType.title),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: BSpace.md)),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
          child: Wrap(
            spacing: BSpace.sm,
            runSpacing: BSpace.sm,
            children: kGenres.take(8).map((g) {
              return LinkWord(
                label: g.label,
                style: BType.label.copyWith(fontSize: 14),
                onTap: () => openTag(context, g, isMood: false),
              );
            }).toList(),
          ),
        ),
      ),
    ];
  }
}

/// An artist's square. When Jamendo has no picture, the plate carries their
/// initials rather than a black hole.
class _ArtistThumb extends StatelessWidget {
  const _ArtistThumb({required this.artist});
  final Artist artist;

  @override
  Widget build(BuildContext context) {
    final initials = artist.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.substring(0, 1).toUpperCase())
        .join();

    return Container(
      decoration: BoxDecoration(border: Border.all(color: BColor.line)),
      child: SizedBox(
        width: 40,
        height: 40,
        child: artist.image.isEmpty
            ? _initials(initials)
            : Image.network(
                artist.art(300),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _initials(initials),
              ),
      ),
    );
  }

  Widget _initials(String s) => ColoredBox(
        color: BColor.surface,
        child: Center(
          child: Text(s, style: BType.monoSmall.copyWith(color: BColor.textMute, fontSize: 11)),
        ),
      );
}
