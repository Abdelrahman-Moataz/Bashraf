import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';
import 'catalogue.dart';
import 'format.dart';
import 'pressable.dart';

/// Turns a Creative Commons URL into the label people recognise.
String licenceLabel(String url) {
  final u = url.toLowerCase();
  if (u.isEmpty) return 'Creative Commons';
  if (u.contains('publicdomain/zero')) return 'CC0 1.0';
  if (u.contains('publicdomain')) return 'Public domain';
  final m = RegExp(r'licenses/([a-z\-]+)/([\d.]+)').firstMatch(u);
  if (m == null) return 'Creative Commons';
  return 'CC ${m.group(1)!.toUpperCase()} ${m.group(2)}';
}

/// The credit sheet, set as a colophon: the last page of a book, which says
/// who made the thing and on what terms it is yours. Jamendo's terms require
/// the artist, Jamendo itself and a link back, so all three are always here.
Future<void> showCreditSheet(
  BuildContext context, {
  required Track track,
  required VoidCallback onOpenArtist,
  required VoidCallback onOpenAlbum,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, controller) => _Colophon(
        track: track,
        controller: controller,
        onOpenArtist: () {
          Navigator.of(ctx).pop();
          onOpenArtist();
        },
        onOpenAlbum: () {
          Navigator.of(ctx).pop();
          onOpenAlbum();
        },
      ),
    ),
  );
}

class _Colophon extends StatelessWidget {
  const _Colophon({
    required this.track,
    required this.controller,
    required this.onOpenArtist,
    required this.onOpenAlbum,
  });

  final Track track;
  final ScrollController controller;
  final VoidCallback onOpenArtist;
  final VoidCallback onOpenAlbum;

  @override
  Widget build(BuildContext context) {
    final share = track.shareUrl.isEmpty ? track.shortUrl : track.shareUrl;
    final via = track.isAudius ? 'Audius' : 'Jamendo';
    final credit = '"${track.name}" by ${track.artistName}, via $via';
    final artistTap = (track.isAudius && track.shortUrl.isNotEmpty)
        ? () async {
            final uri = Uri.tryParse(track.shortUrl);
            if (uri != null) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
        : onOpenArtist;

    return Container(
      decoration: const BoxDecoration(
        color: BColor.ink,
        border: Border(top: BorderSide(color: BColor.brass, width: 1)),
      ),
      child: ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(BSpace.gutter, BSpace.lg, BSpace.gutter, BSpace.giant),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('COLOPHON',
                    style: BType.key.copyWith(color: BColor.brass, letterSpacing: 2.6)),
              ),
              const Lozenge(size: 3),
            ],
          ),
          const SizedBox(height: BSpace.xxl),

          // The title page of this little book.
          Text(
            track.name,
            style: BType.serif.copyWith(fontSize: 32, height: 1.05),
          ),
          const SizedBox(height: BSpace.sm),
          Text(
            track.artistName.toUpperCase(),
            style: BType.monoSmall.copyWith(color: BColor.textSoft, letterSpacing: 1.2),
          ),
          const SizedBox(height: BSpace.xxl),
          const Rule(color: BColor.brassDim),
          const SizedBox(height: BSpace.lg),

          _Entry(label: 'Artist', value: track.artistName, onTap: artistTap),
          if (track.albumId.isNotEmpty)
            _Entry(label: 'Album', value: track.albumName, onTap: onOpenAlbum),
          _Entry(
            label: 'Licence',
            value: track.isAudius ? 'OML · Open Music License' : licenceLabel(track.licenseUrl),
          ),
          _Entry(label: 'Source', value: via),
          _Entry(label: 'Catalogue', value: track.id),
          if (track.releaseDate.isNotEmpty)
            _Entry(label: 'Released', value: track.releaseDate),
          _Entry(label: 'Length', value: clock(track.duration)),

          const SizedBox(height: BSpace.xl),
          const Rule(),
          const SizedBox(height: BSpace.lg),

          Text('THE CREDIT LINE', style: BType.key),
          const SizedBox(height: BSpace.sm),
          Text(credit, style: BType.body.copyWith(color: BColor.text)),
          const SizedBox(height: BSpace.sm),
          Text(
            share.replaceFirst('https://', ''),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BType.monoSmall.copyWith(fontSize: 10),
          ),
          const SizedBox(height: BSpace.lg),
          Row(
            children: [
              Expanded(
                child: PaperButton(
                  label: 'Open on $via',
                  icon: Icons.open_in_new_rounded,
                  onTap: () async {
                    final uri = Uri.tryParse(share);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ),
              const SizedBox(width: BSpace.md),
              SizedBox(
                width: 132,
                child: PaperButton(
                  label: 'Copy',
                  filled: false,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: '$credit $share'));
                    HapticFeedback.selectionClick();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Credit line copied'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: BColor.surfaceHigh,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: BSpace.xxxl),
          const Rule(),
          const SizedBox(height: BSpace.md),
          Text(
            track.isAudius
                ? 'Music shared by the artist on Audius under its Open Music '
                    'License. Nothing here is streamed from a private copy.'
                : 'Music shared by the artist under the licence above and published '
                    'through Jamendo. Nothing here is streamed from a private copy.',
            style: BType.body.copyWith(color: BColor.textSoft, height: 1.55),
          ),
          const SizedBox(height: BSpace.md),
          Text('BASHRAF  ·  SET IN INSTRUMENT SERIF, INTER AND IBM PLEX MONO',
              style: BType.monoSmall.copyWith(fontSize: 8.5, letterSpacing: 1)),
        ],
      ),
    );
  }
}

/// One line of the colophon: label in the left column, value beside it.
class _Entry extends StatelessWidget {
  const _Entry({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: BSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(width: 92, child: Text(label.toUpperCase(), style: BType.key)),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: onTap != null
                  ? BType.bodyStrong.copyWith(
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                      decorationColor: BColor.brassDim,
                    )
                  : BType.bodyStrong.copyWith(fontSize: 14),
            ),
          ),
          if (onTap != null)
            const Icon(Icons.arrow_outward_rounded, size: 12, color: BColor.textFaint),
        ],
      ),
    );

    if (onTap == null) {
      return Column(children: [row, const Rule()]);
    }
    return Column(
      children: [
        Pressable(haptic: false, scale: 0.995, onTap: onTap, child: row),
        const Rule(),
      ],
    );
  }
}
