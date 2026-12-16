import 'package:flutter/material.dart';

import '../core/design/tokens.dart';

/// One cover, in flight.
///
/// The app's signature move: the artwork you touched travels to the place it
/// now lives, instead of a new screen appearing over the old one. A row's cover
/// flies into the mini strip when a track starts, and the strip's cover grows
/// into the player plate and collapses back into the strip when it closes.
class CoverFlight {
  CoverFlight._();

  /// Where the mini strip keeps its art. Everything lands back here.
  static final GlobalKey miniArtKey = GlobalKey();

  static Rect? rectOf(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  static Rect? miniRect() => rectOf(miniArtKey);

  /// Sends the cover from [from] into the mini strip. Waits for the strip to
  /// exist, since a first play creates it on the frame after the tap.
  static void toMini(BuildContext context, {required Rect from, required String url}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || url.isEmpty) return;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlightLayer(
        url: url,
        from: from,
        onDone: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _FlightLayer extends StatefulWidget {
  const _FlightLayer({required this.url, required this.from, required this.onDone});

  final String url;
  final Rect from;
  final VoidCallback onDone;

  @override
  State<_FlightLayer> createState() => _FlightLayerState();
}

class _FlightLayerState extends State<_FlightLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  Rect? _to;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final deadline = DateTime.now().add(const Duration(milliseconds: 900));
    while (mounted && !_finished) {
      final r = CoverFlight.miniRect();
      if (r != null && r.width > 8) {
        setState(() => _to = r);
        await _c.forward();
        _finish();
        return;
      }
      if (DateTime.now().isAfter(deadline)) {
        _finish();
        return;
      }
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final to = _to;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Motion.inOut.transform(_c.value);
          final rect = to == null
              ? widget.from
              : Rect.lerp(widget.from, to, t) ?? widget.from;
          return Stack(
            children: [
              Positioned.fromRect(
                rect: rect,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: BColor.line.withValues(alpha: (1 - t).clamp(0.0, 1.0)),
                    ),
                  ),
                  child: Image.network(
                    widget.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: BColor.surfaceHigh),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The state the player route needs while its cover is in the air.
class PlayerFlight {
  PlayerFlight._();

  static final ValueNotifier<Rect> origin = ValueNotifier<Rect>(Rect.zero);
  static Rect target = Rect.zero;
  static String artUrl = '';
}
