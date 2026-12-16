import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/tokens.dart';

/// A tap target that answers immediately: it dips a little, then settles.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.haptic = true,
    this.onPressChanged,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  /// Lets the child answer the press in its own way, not only by dipping.
  final ValueChanged<bool>? onPressChanged;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down == v) return;
    setState(() => _down = v);
    widget.onPressChanged?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapCancel: widget.onTap == null ? null : () => _set(false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _set(false);
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: _down ? Motion.instant : Motion.fast,
        curve: Motion.out,
        child: widget.child,
      ),
    );
  }
}
