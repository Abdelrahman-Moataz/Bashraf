import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/design/tokens.dart';

/// Album art. Fades in, holds a quiet placeholder, and keeps a hairline so a
/// dark cover still separates from a dark page.
class Cover extends StatelessWidget {
  const Cover({
    super.key,
    required this.url,
    required this.size,
    this.radius = BRadius.md,
    this.border = true,
  });

  final String url;
  final double size;
  final double radius;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: BColor.surfaceHigh),
          child: url.isEmpty
              ? _placeholder()
              : Image.network(
                  url,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  gaplessPlayback: true,
                  frameBuilder: (context, child, frame, wasSync) {
                    if (wasSync) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: Motion.base,
                      curve: Motion.out,
                      child: child,
                    );
                  },
                  errorBuilder: (_, __, ___) => _placeholder(),
                ),
        ),
      ),
    );
  }

  Widget _placeholder() => const Center(
        child: Icon(Icons.album_rounded, color: BColor.textFaint, size: 28),
      );
}

/// A cover with its reflection fading into the page, used behind hero headers.
class CoverGlow extends StatelessWidget {
  const CoverGlow({super.key, required this.url, required this.size, this.radius = BRadius.lg});

  final String url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // A soft copy of the art, blurred and pushed back, so the cover sits
          // in its own light instead of floating on flat black.
          IgnorePointer(
            child: Opacity(
              opacity: 0.55,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                child: Image.network(
                  url,
                  width: size * 0.82,
                  height: size * 0.82,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Cover(url: url, size: size, radius: radius),
        ],
      ),
    );
  }
}
