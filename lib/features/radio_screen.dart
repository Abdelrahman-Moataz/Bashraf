import 'package:flutter/material.dart';

import '../core/api/models.dart';
import '../core/api/radio.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/player/controller.dart';
import '../ui/cover.dart';
import '../ui/mini_player.dart';
import '../ui/nav.dart';
import '../ui/pressable.dart';
import '../ui/skeleton.dart';

/// Live radio, kept apart from everything you can keep.
///
/// A station is a stream: it has no length, no file and no download, so it
/// lives in its own page rather than among the shelves of tracks.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  String _country = '';
  late Future<List<Station>> _future = _load();

  Future<List<Station>> _load() => RadioBrowser.instance.arabic(country: _country);

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return Scaffold(
      backgroundColor: BColor.ink,
      bottomNavigationBar: MiniPlayer(onOpen: () => openPlayer(context)),
      body: FutureBuilder<List<Station>>(
        future: _future,
        builder: (context, snap) {
          final loading = snap.connectionState != ConnectionState.done;
          final stations = snap.data ?? const <Station>[];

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
                            BSpace.gutter, BSpace.lg, BSpace.gutter, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Live',
                                    style: BType.key.copyWith(color: BColor.accent)),
                                const SizedBox(width: BSpace.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: BColor.accentSoft,
                                    borderRadius: BorderRadius.circular(BRadius.full),
                                  ),
                                  child: Text('not kept',
                                      style: BType.meta.copyWith(color: BColor.accent)),
                                ),
                              ],
                            ),
                            const SizedBox(height: BSpace.xs),
                            Text('Radio', style: BType.display.copyWith(fontSize: 34)),
                            const SizedBox(height: 4),
                            Text(
                              'Stations play as they arrive. Nothing is recorded, '
                              'saved or downloaded.',
                              style: BType.meta,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: BSpace.md),
                      SizedBox(
                        height: 44,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                          itemCount: RadioBrowser.countries.length,
                          separatorBuilder: (_, __) => const SizedBox(width: BSpace.sm),
                          itemBuilder: (context, i) {
                            final code = RadioBrowser.countries.keys.elementAt(i);
                            final label = RadioBrowser.countries.values.elementAt(i);
                            final active = code == _country;
                            return Center(
                              child: Pressable(
                                haptic: false,
                                onTap: () => setState(() {
                                  _country = code;
                                  _future = _load();
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: active ? BColor.accent : BColor.surface,
                                    borderRadius: BorderRadius.circular(BRadius.full),
                                  ),
                                  child: Text(
                                    label,
                                    style: BType.label.copyWith(
                                      color: active ? Colors.black : BColor.text,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: BSpace.md),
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
                    padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
                    child: RuledEmpty(
                      label: 'Radio',
                      title: 'The directory did not answer.',
                      note: '${snap.error}',
                      action: 'Try again',
                      onAction: () => setState(() => _future = _load()),
                    ),
                  ),
                )
              else if (stations.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: BSpace.gutter),
                    child: RuledEmpty(
                      label: 'Radio',
                      title: 'No stations for this country.',
                      note: 'Try another country, or All Arabic.',
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: stations.length,
                  itemBuilder: (context, i) {
                    final s = stations[i];
                    final t = s.asTrack();
                    return _StationRow(
                      station: s,
                      playing: player.current?.id == t.id && player.playing,
                      onPlay: () {
                        player.play([t], 0);
                        RadioBrowser.instance.reportPlay(s);
                      },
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

class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.station,
    required this.onPlay,
    this.playing = false,
  });

  final Station station;
  final VoidCallback onPlay;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (station.country.isNotEmpty) station.country,
      if (station.bitrate > 0) '${station.bitrate} kbps ${station.codec}'.trim(),
      if (station.tags.isNotEmpty) station.tags.split(',').take(2).join(' · '),
    ].join(' · ');

    return Semantics(
      container: true,
      button: true,
      label: '${station.name}, live radio${station.country.isEmpty ? '' : ', ${station.country}'}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter, vertical: 3),
        child: Pressable(
          onTap: onPlay,
          child: Container(
            height: BSize.row,
            padding: const EdgeInsets.only(left: BSpace.xs, right: BSpace.xs),
            child: Row(
              children: [
                station.favicon.isEmpty
                    ? Container(
                        width: BSize.rowArt,
                        height: BSize.rowArt,
                        decoration: BoxDecoration(
                          color: BColor.surfaceHigh,
                          borderRadius: BorderRadius.circular(BRadius.xs),
                        ),
                        child: const Icon(Icons.radio_rounded,
                            size: 22, color: BColor.textFaint),
                      )
                    : Cover(
                        url: station.favicon,
                        size: BSize.rowArt,
                        radius: BRadius.xs,
                        border: false,
                      ),
                const SizedBox(width: BSpace.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        station.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BType.bodyStrong.copyWith(
                          fontSize: 15.5,
                          color: playing ? BColor.accent : BColor.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: BColor.accentSoft,
                              borderRadius: BorderRadius.circular(BRadius.full),
                            ),
                            child: Text(
                              'LIVE',
                              style: BType.key.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: BColor.accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: BSpace.sm),
                          Expanded(
                            child: Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: BType.meta,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: BSpace.sm),
                Semantics(
                  container: true,
                  button: true,
                  label: 'Play ${station.name}',
                  excludeSemantics: true,
                  child: Pressable(
                    haptic: false,
                    scale: 0.92,
                    onTap: onPlay,
                    child: SizedBox(
                      width: BSize.tap,
                      height: BSize.tap,
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: playing ? BColor.accent : BColor.accentSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 22,
                            color: playing ? Colors.black : BColor.accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
