import 'package:flutter/material.dart';

import '../core/api/audius.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../ui/catalogue.dart';
import '../ui/mini_player.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';
import 'search_screen.dart';

/// The Arabic side of the Audius shelf.
///
/// Audius has no Arabic genre, so this page is built from what actually
/// exists: Arabic search words as ruled links, and the artists those words
/// find. Nothing here invents a shelf the catalogue cannot fill.
class AudiusShelfScreen extends StatefulWidget {
  const AudiusShelfScreen({super.key});

  /// The words people actually type. Each one is a way in.
  static const words = ['عربي', 'حبيبي', 'طرب', 'راب عربي', 'موسيقى'];

  @override
  State<AudiusShelfScreen> createState() => _AudiusShelfScreenState();
}

class _AudiusShelfScreenState extends State<AudiusShelfScreen> {
  late Future<List<AudiusArtist>> _future = _load();

  Future<List<AudiusArtist>> _load() async {
    final api = Audius.instance;
    final lists = await Future.wait(
      AudiusShelfScreen.words.map((w) => api.artistsFromTracks(w, limit: 20)),
    );
    // One artist can answer two words; the page shows them once.
    final seen = <String>{};
    final out = <AudiusArtist>[];
    for (final list in lists) {
      for (final a in list) {
        if (a.picture.isEmpty) continue;
        if (seen.add(a.id)) out.add(a);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<List<AudiusArtist>>(
        future: _future,
        builder: (context, snap) {
          final loading = snap.connectionState != ConnectionState.done;
          final artists = snap.data ?? const <AudiusArtist>[];
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        color: BColor.text,
                        tooltip: 'Back',
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            BSpace.gutter, BSpace.md, BSpace.gutter, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('SHELF',
                                style: BType.key.copyWith(color: BColor.brass)),
                            const SizedBox(height: BSpace.sm),
                            Text('Arabic',
                                style:
                                    BType.serif.copyWith(fontSize: 34, height: 1.02)),
                            const SizedBox(height: BSpace.sm),
                            Text(
                              'ARTIST-UPLOADED ON AUDIUS  ·  OML',
                              style: BType.monoSmall.copyWith(
                                  fontSize: 9, letterSpacing: 1.1),
                            ),
                            const SizedBox(height: BSpace.lg),
                            Wrap(
                              spacing: BSpace.lg,
                              runSpacing: BSpace.md,
                              children: [
                                for (final w in AudiusShelfScreen.words)
                                  LinkWord(
                                    label: w,
                                    style: BType.serifSmall.copyWith(fontSize: 21),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            SearchScreen(initialQuery: w),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: BSpace.xxl),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
                        child: SectionMark(number: 'I', label: 'Artists'),
                      ),
                    ],
                  ),
                ),
              ),
              if (loading)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 210,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: BSpace.gutter),
                      itemCount: 4,
                      itemBuilder: (_, __) => const Padding(
                        padding: EdgeInsets.only(right: BSpace.md),
                        child: SkeletonBlock(width: 150, height: 150),
                      ),
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 230,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                      itemCount: artists.length,
                      separatorBuilder: (_, __) => const SizedBox(width: BSpace.md),
                      itemBuilder: (context, i) {
                        final a = artists[i];
                        return Plate(
                          url: a.picture,
                          size: 150,
                          title: a.name,
                          meta: a.trackCount > 0 ? '${a.trackCount} TRACKS' : '',
                          onTap: () => openAudiusArtist(context, a.id),
                        );
                      },
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: BSpace.huge)),
            ],
          );
        },
      ),
    );
  }
}
