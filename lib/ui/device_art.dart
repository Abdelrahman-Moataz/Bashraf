import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/api/models.dart';
import '../core/design/tokens.dart';
import '../core/design/type.dart';

/// The artwork a phone file carries inside itself. Most songs on a phone have
/// it; when one does not, this says so with a plate rather than an empty box.
class DeviceArt extends StatefulWidget {
  const DeviceArt({super.key, required this.track, required this.size, this.radius = 0});

  final Track track;
  final double size;
  final double radius;

  @override
  State<DeviceArt> createState() => _DeviceArtState();
}

class _DeviceArtState extends State<DeviceArt> {
  Uint8List? _bytes;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (kIsWeb) {
      setState(() => _done = true);
      return;
    }
    final id = int.tryParse(widget.track.id.split(':').last);
    if (id == null) {
      setState(() => _done = true);
      return;
    }
    try {
      final bytes = await OnAudioQuery().queryArtwork(
        id,
        ArtworkType.AUDIO,
        size: 600,
        format: ArtworkFormat.JPEG,
      );
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _done = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _done = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover, width: widget.size, height: widget.size)
            : Container(
                color: BColor.surfaceHigh,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.music_note_rounded,
                      size: widget.size * 0.22,
                      color: BColor.textFaint,
                    ),
                    if (_done && widget.size >= 200) ...[
                      const SizedBox(height: 12),
                      Text('No artwork in this file', style: BType.meta),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
