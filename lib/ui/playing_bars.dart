import 'package:flutter/material.dart';

import '../core/design/tokens.dart';

/// Three bars that breathe while a track plays. Replaces a static "now playing"
/// icon so the list tells you something is moving.
class PlayingBars extends StatefulWidget {
  const PlayingBars({super.key, required this.color, this.playing = true, this.size = 14});

  final Color color;
  final bool playing;
  final double size;

  @override
  State<PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<PlayingBars> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant PlayingBars old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.playing && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(3, (i) {
              final phase = (t + i * 0.28) % 1.0;
              final h = 0.35 + 0.65 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2);
              return Container(
                width: widget.size / 5,
                height: widget.size * h,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

/// The small ember dot that marks the row currently loaded in the player.
class LiveDot extends StatelessWidget {
  const LiveDot({super.key, this.size = 6});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: BColor.brass, shape: BoxShape.circle),
    );
  }
}
