import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import '../core/downloads/downloads.dart';
import '../core/library/library_store.dart';
import '../core/player/controller.dart';
import '../features/album_screen.dart';
import '../core/api/audius.dart';
import '../features/artist_screen.dart';
import '../features/audius_artist_screen.dart';
import '../features/audius_shelf_screen.dart';
import '../features/tag_screen.dart';
import 'catalogue.dart';
import 'credit_sheet.dart';
import 'flight.dart';
import 'player_screen.dart';
import 'pressable.dart';

/// Every page in the app arrives the same way: it fades in and lifts a hair.
/// No stock Material transition anywhere.
Route<T> paperRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: Motion.base,
    reverseTransitionDuration: Motion.fast,
    settings: RouteSettings(name: page.runtimeType.toString()),
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.out,
        reverseCurve: Motion.inOut,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// The full player, from anywhere. The cover travels up out of the strip.
void openPlayer(BuildContext context) {
  final player = PlayerScope.read(context);
  final track = player.current;
  if (track == null) return;
  HapticFeedback.lightImpact();

  final media = MediaQuery.of(context);
  final width = media.size.width;
  // Exactly where the plate is drawn: under the 48pt header and its rule.
  final target = Rect.fromLTWH(0, media.padding.top + 53, width, width);
  final from = CoverFlight.miniRect() ?? target;

  Navigator.of(context, rootNavigator: true).push(
    PlayerRoute(from: from, target: target, artUrl: track.art(600)),
  );
}

void openAlbum(BuildContext context, String id) {
  // An Audius row has no album page yet: an empty id would only draw an error,
  // so this does nothing rather than pretending.
  if (id.isEmpty) return;
  Navigator.of(context).push(paperRoute(AlbumScreen(albumId: id)));
}

void openAudiusShelf(BuildContext context) {
  Navigator.of(context).push(paperRoute(const AudiusShelfScreen()));
}

/// An artist on the Audius shelf, in the app's own page rather than the browser.
void openAudiusArtist(BuildContext context, String artistId) {
  Navigator.of(context).push(paperRoute(
    AudiusArtistScreen(artistId: Audius.bareUserId(artistId)),
  ));
}

void openArtist(BuildContext context, String id) {
  // Audius artists are opened from the credit sheet, in the browser, until
  // this shelf has its own artist page.
  if (id.startsWith('audius:')) return;
  Navigator.of(context).push(paperRoute(ArtistScreen(artistId: id)));
}

void openTag(BuildContext context, Tag tag, {required bool isMood}) {
  Navigator.of(context).push(paperRoute(TagScreen(tag: tag, isMood: isMood)));
}

/// The per-track menu: a ruled list, not a Material sheet with rounded ears.
Future<void> showTrackMenu(BuildContext context, Track track) {
  final player = PlayerScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: BColor.inkRaised,
        border: Border(top: BorderSide(color: BColor.brass, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TRACK', style: BType.key.copyWith(color: BColor.brass)),
                  const SizedBox(height: BSpace.sm),
                  Text(
                    track.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BType.serifSmall.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 2),
                  Text(track.artistName.toUpperCase(), style: BType.monoSmall),
                ],
              ),
            ),
            const Rule(),
            _item(ctx, 'Play now', () {
              Navigator.of(ctx).pop();
              player.play([track], 0);
            }),
            _item(ctx, 'Go to album', () {
              Navigator.of(ctx).pop();
              openAlbum(context, track.albumId);
            }),
            _item(ctx, 'Go to artist', () {
              Navigator.of(ctx).pop();
              openArtist(context, track.artistId);
            }),
            () {
              final pl = PlayerScope.read(context);
              final st = pl.downloads.stateOf(track.id);
              if (st.status == DownloadStatus.done) {
                return _item(ctx, 'Remove from the device', () {
                  Navigator.of(ctx).pop();
                  pl.removeDownload(track);
                });
              }
              if (st.status == DownloadStatus.running) {
                return _item(ctx, 'Keeping it on the device', () {
                  Navigator.of(ctx).pop();
                });
              }
              return _item(ctx,
                  'Keep on the device · ${pl.settings.lossless ? 'FLAC' : 'MP3 128'}', () {
                Navigator.of(ctx).pop();
                pl.downloadTrack(track);
              });
            }(),
            // The two things he does with a track, as ruled blocks rather than
            // a line of text that reads as a label.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  BSpace.gutter, BSpace.md, BSpace.gutter, BSpace.md),
              child: Row(
                children: [
                  Expanded(
                    child: PaperButton(
                      label: LibraryScope.read(context).isLiked(track.id)
                          ? 'LIKED'
                          : 'LIKE',
                      filled: false,
                      marked: LibraryScope.read(context).isLiked(track.id),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        LibraryScope.read(context).toggleLike(track);
                      },
                    ),
                  ),
                  const SizedBox(width: BSpace.sm),
                  Expanded(
                    child: PaperButton(
                      label: 'ADD TO LIST',
                      filled: false,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        showAddToList(context, track);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Rule(),
            _item(ctx, 'Credit and licence', () {
              Navigator.of(ctx).pop();
              showCreditSheet(
                context,
                track: track,
                onOpenArtist: () => openArtist(context, track.artistId),
                onOpenAlbum: () => openAlbum(context, track.albumId),
              );
            }),
            const SizedBox(height: BSpace.sm),
          ],
        ),
      ),
    ),
  );
}

/// The sheet that puts a track into one of his lists, or makes a new one.
Future<void> showAddToList(BuildContext context, Track track) {
  final library = LibraryScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: BColor.inkRaised,
        border: Border(top: BorderSide(color: BColor.brass, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ADD TO A LIST',
                      style: BType.key.copyWith(color: BColor.brass, letterSpacing: 2)),
                  const SizedBox(height: BSpace.sm),
                  Text(
                    track.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BType.serifSmall.copyWith(fontSize: 20),
                  ),
                ],
              ),
            ),
            const Rule(),
            for (final p in library.playlists)
              _item(ctx, p.name, () {
                library.addToPlaylist(p.id, track);
                Navigator.of(ctx).pop();
              }),
            _item(ctx, 'New list', () async {
              final name = await _askName(ctx);
              if (name == null) return;
              final p = library.createPlaylist(name);
              library.addToPlaylist(p.id, track);
              if (ctx.mounted) Navigator.of(ctx).pop();
            }),
            const SizedBox(height: BSpace.sm),
          ],
        ),
      ),
    ),
  );
}

Future<String?> _askName(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: BColor.inkRaised,
      title: Text('Name the list', style: BType.headline),
      content: TextField(
        controller: controller,
        autofocus: true,
        style: BType.body.copyWith(color: BColor.text),
        cursorColor: BColor.brass,
        decoration: InputDecoration(
          hintText: 'Late night',
          hintStyle: BType.body.copyWith(color: BColor.textMute),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: BColor.line),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: BColor.brass),
          ),
        ),
        onSubmitted: (v) => Navigator.of(ctx).pop(v),
      ),
      actions: [
        Pressable(
          haptic: false,
          onTap: () => Navigator.of(ctx).pop(),
          child: Padding(
            padding: const EdgeInsets.all(BSpace.md),
            child: Text('CANCEL', style: BType.key),
          ),
        ),
        Pressable(
          haptic: false,
          onTap: () => Navigator.of(ctx).pop(controller.text),
          child: Padding(
            padding: const EdgeInsets.all(BSpace.md),
            child: Text('MAKE IT',
                style: BType.key.copyWith(color: BColor.brass)),
          ),
        ),
      ],
    ),
  );
}

Widget _item(BuildContext sheetContext, String label, VoidCallback onTap) {
  return Column(
    children: [
      Pressable(
        scale: 0.995,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter, vertical: BSpace.lg),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: BType.key.copyWith(color: BColor.text, letterSpacing: 1.6),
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
  );
}
