import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import 'pressable.dart';

/// A separator. Quiet, and never the thing that makes a shape.
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0, this.color = BColor.lineSoft});
  final double indent;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: EdgeInsets.only(left: indent),
        color: color,
      );
}

/// Kept so older layouts still line up.
const double kSectionNumeralColumn = 30;

/// A section head: the title, and an action on the right when there is one.
/// No numeral, no rule: the cards underneath say where the section stops.
class SectionMark extends StatelessWidget {
  const SectionMark({super.key, required this.number, required this.label, this.trailing});

  final String number;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BSpace.gutter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Text(label, style: BType.title)),
          if (trailing != null) ...[
            const SizedBox(width: BSpace.md),
            Pressable(
              haptic: false,
              onTap: null,
              child: Text(
                trailing!,
                style: BType.label.copyWith(color: BColor.accent, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three lozenges. Kept for the places that use it as a small mark.
class Lozenge extends StatelessWidget {
  const Lozenge({super.key, this.size = 4, this.color = BColor.accent});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget d() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size)),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [d(), const SizedBox(width: 5), d(), const SizedBox(width: 5), d()],
    );
  }
}

/// A picture of a record: rounded art, its name under it, and nothing else
/// competing for the eye.
class Plate extends StatelessWidget {
  const Plate({
    super.key,
    required this.url,
    required this.size,
    required this.title,
    required this.meta,
    required this.onTap,
    this.index,
  });

  final String url;
  final double size;
  final String title;
  final String meta;
  final VoidCallback onTap;
  final String? index;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(BRadius.lg),
              child: SizedBox(
                width: size,
                height: size,
                child: url.isEmpty
                    ? const ColoredBox(color: BColor.surfaceHigh)
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => const ColoredBox(color: BColor.surfaceHigh),
                      ),
              ),
            ),
            const SizedBox(height: BSpace.sm),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: BType.bodyStrong.copyWith(fontSize: 14.5, height: 1.25),
            ),
            const SizedBox(height: 2),
            Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: BType.meta),
          ],
        ),
      ),
    );
  }
}

/// The button. A filled violet pill for the one thing a page wants you to do,
/// a soft card for the second thing, and both of them tall enough to hit.
class PaperButton extends StatefulWidget {
  const PaperButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = true,
    this.icon,
    this.marked,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final IconData? icon;

  /// null for no mark, false for an empty one, true for a filled heart.
  final bool? marked;

  @override
  State<PaperButton> createState() => _PaperButtonState();
}

class _PaperButtonState extends State<PaperButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final filled = widget.filled;
    final down = _down && enabled;
    final bg = filled
        ? (down ? BColor.accent.withValues(alpha: 0.82) : BColor.accent)
        : (down ? BColor.surfaceHigh : BColor.surface);
    final fg = filled ? Colors.black : BColor.text;
    final border = filled ? Colors.transparent : (down ? BColor.accentDim : BColor.line);

    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: Pressable(
      onTap: widget.onTap,
      scale: 0.98,
      onPressChanged: (v) => setState(() => _down = v),
      child: AnimatedContainer(
        duration: Motion.instant,
        height: 48,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: BSpace.lg),
        decoration: BoxDecoration(
          color: enabled ? bg : (filled ? BColor.accentDim : BColor.surface),
          borderRadius: BorderRadius.circular(BRadius.full),
          border: Border.all(color: enabled ? border : BColor.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 20, color: fg),
              const SizedBox(width: BSpace.sm),
            ],
            if (widget.marked != null) ...[
              _StampMark(filled: widget.marked!, color: fg),
              const SizedBox(width: BSpace.sm),
            ],
            Text(
              widget.label,
              style: BType.label.copyWith(color: fg, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// The label above a page's own title, used by genre, album and artist pages.
class PageLabel extends StatelessWidget {
  const PageLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: BType.key.copyWith(color: BColor.accent),
      );
}

/// A choice, as a pill you can hit. Used for genres, moods, and anything else
/// the app offers as a set of words.
class LinkWord extends StatefulWidget {
  const LinkWord({super.key, required this.label, required this.onTap, this.style, this.color});

  final String label;
  final VoidCallback onTap;
  final TextStyle? style;
  final Color? color;

  @override
  State<LinkWord> createState() => _LinkWordState();
}

class _LinkWordState extends State<LinkWord> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.style ?? BType.label.copyWith(fontSize: 14);
    return Semantics(
      container: true,
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: Motion.instant,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _down ? BColor.accentSoft : BColor.surface,
          borderRadius: BorderRadius.circular(BRadius.full),
          border: Border.all(color: _down ? BColor.accentDim : BColor.line),
        ),
        child: Text(
          widget.label,
          style: base.copyWith(
            color: _down ? BColor.text : (widget.color ?? BColor.text),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      ),
    );
  }
}

/// The words that say a song is on the phone rather than in a catalogue.
/// Words first, because a colour alone is not readable in daylight.
class DeviceBadge extends StatelessWidget {
  const DeviceBadge({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 2 : 3),
      decoration: BoxDecoration(
        color: BColor.surfaceHigh,
        borderRadius: BorderRadius.circular(BRadius.full),
        border: Border.all(color: BColor.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.phone_android_rounded,
              size: compact ? 11 : 13, color: BColor.textSoft),
          const SizedBox(width: 4),
          Text(
            'On device',
            style: BType.key.copyWith(
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: BColor.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// A kept state inside a button: an outlined heart when off, a filled one when
/// on. The word alone read as a caption.
class _StampMark extends StatelessWidget {
  const _StampMark({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Icon(
      filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: 17,
      color: color,
    );
  }
}
