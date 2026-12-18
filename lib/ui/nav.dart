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
import '../features/radio_screen.dart';
import '../features/tag_screen.dart';
import 'catalogue.dart';
import 'credit_sheet.dart';
import 'flight.dart';
import 'player_screen.dart';
import '../features/playlist_screen.dart';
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

/// Live radio has its own page: a station is not a track you can keep.
void openRadio(BuildContext context) {
  Navigator.of(context).push(paperRoute(const RadioScreen()));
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

/// One of his own lists, in its own page.
void openPlaylist(BuildContext context, String playlistId) {
  Navigator.of(context).push(paperRoute(PlaylistScreen(playlistId: playlistId)));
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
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
                  Text(
                    track.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BType.title,
                  ),
                  const SizedBox(height: 2),
                  Text(track.artistName, style: BType.meta),
                ],
              ),
            ),
            _item(ctx, 'Play now', () {
              Navigator.of(ctx).pop();
              player.play([track], 0);
            }),
            if (!track.isDevice)
              _item(ctx, 'Go to album', () {
                Navigator.of(ctx).pop();
                openAlbum(context, track.albumId);
              }),
            if (!track.isDevice)
              _item(ctx, 'Go to artist', () {
                Navigator.of(ctx).pop();
                openArtist(context, track.artistId);
              }),
            if (!track.isDevice && !track.isRadio)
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
            if (!track.isDevice && !track.isRadio) ...[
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
            ],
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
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
                  Text('Add to a list', style: BType.title),
                  const SizedBox(height: 2),
                  Text(
                    track.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BType.meta,
                  ),
                ],
              ),
            ),
            for (final p in library.playlists)
              _item(ctx, p.name, () {
                library.addToPlaylist(p.id, track);
                Navigator.of(ctx).pop();
              }),
            _item(ctx, 'New list', () async {
              final name = await askListName(ctx);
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

Future<String?> askListName(BuildContext context, {String? initial}) {
  final controller = TextEditingController(text: initial ?? '');
  controller.selection =
      TextSelection(baseOffset: 0, extentOffset: controller.text.length);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: BColor.inkRaised,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BRadius.lg)),
      title: Text('Name the list', style: BType.title),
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
            child: Text('Cancel', style: BType.label),
          ),
        ),
        Pressable(
          haptic: false,
          onTap: () => Navigator.of(ctx).pop(controller.text),
          child: Padding(
            padding: const EdgeInsets.all(BSpace.md),
            child: Text('Make it',
                style: BType.label.copyWith(color: BColor.accent)),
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
          padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: BType.bodyStrong.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: BColor.textMute),
            ],
          ),
        ),
      ),
    ],
  );
}
