import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Android 13 and up hide the notification card and the lock-screen panel
/// behind a runtime permission. Playback keeps working without it, which is
/// exactly why the gap is easy to miss, so the app asks the first time a track
/// starts and then says plainly on the player if it was refused.
class Notifications extends ChangeNotifier {
  bool _asked = false;

  /// null until asked (or where asking does not apply, such as the browser).
  bool? _granted;
  bool? get granted => _granted;

  /// Asks once, at the moment it first matters.
  Future<void> ensureAsked() async {
    if (_asked) return;
    _asked = true;
    // The browser has no such permission; there is nothing to ask and nothing
    // to warn about there.
    if (kIsWeb) {
      _granted = null;
      return;
    }
    try {
      final status = await Permission.notification.status;
      if (status.isGranted) {
        _granted = true;
      } else if (status.isDenied) {
        final result = await Permission.notification.request();
        _granted = result.isGranted;
      } else {
        // Permanently refused or blocked by policy: asking again does nothing,
        // the settings route is the only way back.
        _granted = false;
      }
    } catch (_) {
      _granted = null;
    }
    notifyListeners();
  }

  /// Re-reads the answer, for when he comes back from the settings screen.
  Future<void> refresh() async {
    try {
      _granted = (await Permission.notification.status).isGranted;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }
}
