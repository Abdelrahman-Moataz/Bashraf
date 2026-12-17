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

  /// The words people actually type, and the artists they type by name.
  /// Each one is a way in; together they are what the shelf can reach.
  static const words = [
    'عربي',
    'حبيبي',
    'طرب',
    'راب عربي',
    'موسيقى',
    'فيروز',
    'عمرو دياب',
    'نانسي عجرم',
    'كاظم الساهر',
    'محمد منير',
    'وردة',
    'صباح',
    'راشد الماجد',
    'شيرين',
    'تامر حسني',
  ];

  @override
  State<AudiusShelfScreen> createState() => _AudiusShelfScreenState();
}

class _AudiusShelfScreenState extends State<AudiusShelfScreen> {
  late Future<List<AudiusArtist>> _future = _load();

  Future<List<AudiusArtist>> _load() async {
    final api = Audius.instance;
    // One artist can answer two words; the page shows them once. Words are
    // asked a few at a time: fifteen at once gets the shelf rate-limited, and
    // a rate-limited shelf looks empty.
    final seen = <String>{};
    final out = <AudiusArtist>[];
    for (var i = 0; i < AudiusShelfScreen.words.length; i += 3) {
      final batch = AudiusShelfScreen.words.skip(i).take(3);
      final lists = await Future.wait(batch.map((w) =>
          api.artistsFromTracks(w, limit: 12).catchError((Object _) => const <AudiusArtist>[])));
      for (final list in lists) {
        for (final a in list) {
          if (a.picture.isEmpty) continue;
          if (seen.add(a.id)) out.add(a);
        }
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
                            Text('Shelf', style: BType.key.copyWith(color: BColor.accent)),
                            const SizedBox(height: BSpace.xs),
                            Text('Arabic', style: BType.display.copyWith(fontSize: 34)),
                            const SizedBox(height: 4),
                            Text('Artist uploaded on Audius · OML', style: BType.meta),
                            const SizedBox(height: BSpace.lg),
                            Wrap(
                              spacing: BSpace.sm,
                              runSpacing: BSpace.sm,
                              children: [
                                for (final w in AudiusShelfScreen.words)
                                  LinkWord(
                                    label: w,
                                    style: BType.label.copyWith(fontSize: 14),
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
                          meta: a.trackCount > 0 ? '${a.trackCount} tracks' : '',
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
