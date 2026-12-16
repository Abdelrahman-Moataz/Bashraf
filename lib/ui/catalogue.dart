import 'package:flutter/material.dart';

import '../core/design/tokens.dart';
import '../core/design/type.dart';
import 'pressable.dart';

/// A hairline. The main structural element of the whole app.
class Rule extends StatelessWidget {
  const Rule({super.key, this.indent = 0, this.color = BColor.line});
  final double indent;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        height: 1,
        margin: EdgeInsets.only(left: indent),
        color: color,
      );
}

/// The column every section numeral sits in, so the marks stack down the page
/// instead of drifting with the width of their own label.
const double kSectionNumeralColumn = 30;

/// A numbered section head: "II — GENRES —————————".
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
        children: [
          SizedBox(
            width: kSectionNumeralColumn,
            child: Text(number, style: BType.key.copyWith(color: BColor.brass)),
          ),
          Text(label.toUpperCase(), style: BType.keyBright),
          const SizedBox(width: BSpace.md),
          const Expanded(child: Rule()),
          if (trailing != null) ...[
            const SizedBox(width: BSpace.md),
            Text(trailing!.toUpperCase(), style: BType.key),
          ],
        ],
      ),
    );
  }
}

/// Three lozenges. A small, repeated mark that belongs to this app alone.
class Lozenge extends StatelessWidget {
  const Lozenge({super.key, this.size = 4, this.color = BColor.brass});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget d() => Transform.rotate(
          angle: 0.785398,
          child: Container(width: size, height: size, color: color),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [d(), const SizedBox(width: 5), d(), const SizedBox(width: 5), d()],
    );
  }
}

/// A framed picture of a record, with its caption set below rather than
/// printed over the art. This is the shape the catalogue is built from.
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
            Container(
              decoration: BoxDecoration(border: Border.all(color: BColor.line)),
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
              style: BType.serifSmall.copyWith(fontSize: 17, height: 1.15),
            ),
            const SizedBox(height: 3),
            Text(meta.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: BType.monoSmall),
          ],
        ),
      ),
    );
  }
}

/// A flat rectangular button. Paper fill for the primary action, a rule for
/// the secondary one. No pills.
///
/// It answers a press in the ink: a filled block goes brass under the finger,
/// an outlined one takes a brass rule.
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

  /// null for no mark, false for an empty one, true for a filled brass stamp.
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
    final bg = filled ? (down ? BColor.brass : BColor.text) : Colors.transparent;
    final fg = filled ? BColor.ink : (down ? BColor.brass : BColor.text);
    final border = filled ? bg : (down ? BColor.brass : BColor.line);

    return Pressable(
      onTap: widget.onTap,
      scale: 0.98,
      onPressChanged: (v) => setState(() => _down = v),
      child: AnimatedContainer(
        duration: Motion.instant,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? bg : (filled ? BColor.textFaint : Colors.transparent),
          border: Border.all(color: enabled ? border : BColor.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 17, color: fg),
              const SizedBox(width: BSpace.sm),
            ],
            if (widget.marked != null) ...[
              _StampMark(filled: widget.marked!, color: fg),
              const SizedBox(width: BSpace.sm),
            ],
            Text(
              widget.label.toUpperCase(),
              style: BType.key.copyWith(color: fg, letterSpacing: 1.5),
            ),
          ],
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
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: BType.key);
}

/// A word that behaves like a link: serif or mono, with a hairline under it.
/// Used wherever the app offers a set of choices as words rather than chips.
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
    final base = widget.style ?? BType.serifSmall.copyWith(fontSize: 25);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      // The underline is drawn by the text itself, so it is exactly as wide as
      // the word and the words keep flowing next to each other.
      child: Text(
        widget.label,
        style: base.copyWith(
          color: _down ? BColor.brass : (widget.color ?? BColor.text),
          decoration: TextDecoration.underline,
          decorationColor: _down ? BColor.brass : BColor.brassDim,
          decorationThickness: 1,
        ),
      ),
    );
  }
}

/// The little lozenge that carries a kept state inside a button: an empty rule
/// when off, a filled stamp when on. The word alone read as a caption.
class _StampMark extends StatelessWidget {
  const _StampMark({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.7853981634,
      child: AnimatedContainer(
        duration: Motion.instant,
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          border: Border.all(color: color, width: 1.1),
        ),
      ),
    );
  }
}
