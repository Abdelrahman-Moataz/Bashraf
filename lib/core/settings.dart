import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much data the app is allowed to spend. One setting, one place, and the
/// player always says what is actually streaming.
enum AudioQuality { best, saver }

class Settings extends ChangeNotifier {
  static const _key = 'bashraf.quality.v1';

  AudioQuality _quality = AudioQuality.best;
  AudioQuality get quality => _quality;

  bool get lossless => _quality == AudioQuality.best;

  String get label =>
      lossless ? 'Best available · FLAC' : 'Save data · MP3 128';

  /// The format to ask the catalogue for.
  String get audioFormat => lossless ? 'flac' : 'mp32';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final v = p.getString(_key);
      if (v == 'saver') _quality = AudioQuality.saver;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setQuality(AudioQuality q) async {
    if (_quality == q) return;
    _quality = q;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, q == AudioQuality.saver ? 'saver' : 'best');
    } catch (_) {}
  }
}
