import 'package:flutter/material.dart';

import '../core/design/tokens.dart';

/// A seek control drawn by hand: a hairline that thickens as you grab it, with
/// a thumb that only appears while you are holding it.
class SeekBar extends StatefulWidget {
  const SeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.color = Colors.white,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<double> onSeek;
  final Color color;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _drag;

  double get _fraction {
    if (_drag != null) return _drag!;
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final dragging = _drag != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void update(double dx) {
          setState(() => _drag = (dx / width).clamp(0.0, 1.0));
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) => update(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => update(d.localPosition.dx),
          onHorizontalDragEnd: (_) {
            final f = _drag;
            setState(() => _drag = null);
            if (f != null) widget.onSeek(f);
          },
          onTapDown: (d) => update(d.localPosition.dx),
          onTapUp: (_) {
            final f = _drag;
            setState(() => _drag = null);
            if (f != null) widget.onSeek(f);
          },
          child: SizedBox(
            height: 28,
            child: Center(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: dragging ? 6 : 4,
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: _fraction,
                    child: Container(
                      height: dragging ? 6 : 4,
                      decoration: BoxDecoration(
                        color: BColor.brass,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                  if (dragging)
                    Align(
                      alignment: Alignment(_fraction * 2 - 1, 0),
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: BColor.brass,
                          shape: BoxShape.rectangle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Round transport button. [primary] is the big filled play control.
class TransportButton extends StatefulWidget {
  const TransportButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 24,
    this.primary = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool primary;

  @override
  State<TransportButton> createState() => _TransportButtonState();
}

class _TransportButtonState extends State<TransportButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.92 : 1,
        duration: _down ? Motion.instant : Motion.fast,
        curve: Motion.out,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: widget.primary
              ? const BoxDecoration(color: BColor.text, shape: BoxShape.circle)
              : null,
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.primary ? BColor.ink : BColor.text,
          ),
        ),
      ),
    );
  }
}
