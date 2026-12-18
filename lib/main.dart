import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/api/jamendo.dart';
import 'core/device/device_library.dart';
import 'core/downloads/downloads.dart';
import 'core/library/library_store.dart';
import 'core/notifications.dart';
import 'core/settings.dart';
import 'core/player/controller.dart';
import 'core/player/handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF0B0908),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final handler = await _boot();

  final settings = Settings();
  await settings.load();
  Jamendo.instance.setAudioFormat(settings.audioFormat);

  final library = Library();
  await library.load();

  // Leaving the app is not the only way it can end. Write whatever is still
  // waiting the moment it goes to the background or the screen locks.
  AppLifecycleListener(
    onPause: () => unawaited(library.flush()),
    onHide: () => unawaited(library.flush()),
    onDetach: () => unawaited(library.flush()),
  );

  // The phone's own music: the last scan is shown at once, and nothing is
  // asked for until he opens the section that offers it.
  unawaited(DeviceLibrary.instance.loadCache());

  final downloads = DownloadStore();
  await downloads.load();
  handler.downloads = downloads;

  final notifications = Notifications();
  final controller =
      PlayerController(handler, library, downloads, settings, notifications);
  // Where he stopped, back on the strip, paused and ready.
  final resume = library.resume;
  if (resume != null && resume.track != null) {
    unawaited(controller.restore(resume));
  }
  runApp(BashrafApp(controller: controller, library: library));
}

/// audio_service is what gives the lock screen, the notification and the
/// headphone buttons something to talk to. Where it cannot start (a browser,
/// for instance) playback still works, just without those controls.
Future<BashrafHandler> _boot() async {
  try {
    return await AudioService.init(
      builder: BashrafHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.bashraf.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidShowNotificationBadge: false,
        preloadArtwork: true,
      ),
    );
  } catch (_) {
    return BashrafHandler();
  }
}
