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

/// A genre or a mood: one Jamendo tag, its tracks, playable straight away.
class TagScreen extends StatefulWidget {
  const TagScreen({super.key, required this.tag, required this.isMood});

  final Tag tag;
  final bool isMood;

  @override
  State<TagScreen> createState() => _TagScreenState();
}

class _TagScreenState extends State<TagScreen> {
  late Future<List<Track>> _future = _load();

  Future<List<Track>> _load() {
    final api = Jamendo.instance;
    return widget.isMood
        ? api.tracks(mood: widget.tag.value, limit: 40)
        : api.tracks(tag: widget.tag.value, limit: 40);
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<List<Track>>(
        future: _future,
        builder: (context, snap) {
          final tracks = snap.data ?? const <Track>[];
          final loading = snap.connectionState != ConnectionState.done;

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
                            Text(widget.isMood ? 'Mood' : 'Genre',
                                style: BType.key.copyWith(color: BColor.accent)),
                            const SizedBox(height: BSpace.sm),
                            Text(widget.tag.label, style: BType.display.copyWith(fontSize: 34)),
                            const SizedBox(height: 4),
                            Text(
                              loading
                                  ? 'Loading'
                                  : '${tracks.length} tracks from Jamendo',
                              style: BType.meta,
                            ),
                            const SizedBox(height: BSpace.lg),
                            SizedBox(
                              width: 160,
                              child: PaperButton(
                                label: 'Play all',
                                icon: Icons.play_arrow_rounded,
                                onTap: tracks.isEmpty ? null : () => player.play(tracks, 0),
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
              if (loading)
                SliverList.builder(
                  itemCount: 8,
                  itemBuilder: (_, __) => const SkeletonRow(art: true, index: false),
                )
              else if (snap.hasError)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(BSpace.gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RuledEmpty(
                          label: widget.isMood ? 'Mood' : 'Genre',
                          title: 'Nothing came back for this tag.',
                          note: '${snap.error}',
                          action: 'Try again',
                          onAction: () => setState(() => _future = _load()),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: tracks.length,
                  itemBuilder: (context, i) {
                    final t = tracks[i];
                    return TrackRow(
                      track: t,
                      number: i + 1,
                      showArt: true,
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
        },
      ),
    );
  }
}
