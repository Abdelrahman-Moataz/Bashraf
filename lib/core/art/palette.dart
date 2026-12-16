import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

/// Colours pulled out of an album cover, so every screen is tinted by the art
/// it is showing rather than by a fixed theme.
class ArtPalette {
  const ArtPalette({required this.deep, required this.wash, required this.accent});

  /// The darkest end of the gradient, used behind the status bar.
  final Color deep;

  /// The colour that bleeds out of the cover into the page.
  final Color wash;

  /// A bright sample for the small details: the playing bar, a highlight.
  final Color accent;

  static const ArtPalette fallback = ArtPalette(
    deep: Color(0xFF0B0A0E),
    wash: Color(0xFF2A2430),
    accent: Color(0xFFFF6B3D),
  );

  static final Map<String, ArtPalette> _cache = {};

  static ArtPalette? cached(String url) => _cache[url];

  static Future<ArtPalette> of(String url) async {
    if (url.isEmpty) return fallback;
    final hit = _cache[url];
    if (hit != null) return hit;
    try {
      final palette = await PaletteGenerator.fromImageProvider(
        NetworkImage(url),
        size: const Size(96, 96),
        maximumColorCount: 16,
      );
      final result = _build(palette);
      _cache[url] = result;
      return result;
    } catch (_) {
      // A missing or blocked image must never break a screen.
      _cache[url] = fallback;
      return fallback;
    }
  }

  static ArtPalette _build(PaletteGenerator palette) {
    final base = palette.darkVibrantColor ??
        palette.vibrantColor ??
        palette.darkMutedColor ??
        palette.mutedColor ??
        palette.dominantColor;
    final swatch = base?.color ?? fallback.wash;

    final deep = _tune(swatch, saturation: 0.45, lightness: 0.055);
    final wash = _tune(swatch, saturation: 0.55, lightness: 0.24);
    final accent = _tune(
      (palette.vibrantColor ?? palette.lightVibrantColor ?? base)?.color ?? swatch,
      saturation: 0.75,
      lightness: 0.62,
    );
    return ArtPalette(deep: deep, wash: wash, accent: accent);
  }

  static Color _tune(Color c, {required double saturation, required double lightness}) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withSaturation(saturation.clamp(0.0, 1.0))
        .withLightness(lightness.clamp(0.0, 1.0))
        .toColor();
  }

  /// The vertical wash behind a hero: art colour at the top, ink at the bottom.
  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [wash.withValues(alpha: 0.85), deep, const Color(0xFF08080A)],
        stops: const [0.0, 0.55, 1.0],
      );

  /// A diagonal tint used behind list headers and the player.
  LinearGradient get glowGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          wash.withValues(alpha: 0.9),
          deep.withValues(alpha: 0.95),
          const Color(0xFF08080A),
        ],
        stops: const [0.0, 0.5, 1.0],
      );
}
