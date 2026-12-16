package app.bashraf.bashraf

import com.ryanheise.audioservice.AudioServiceActivity

/// AudioServiceActivity rather than FlutterActivity: the notification and the
/// lock screen open the app through the service, which needs this base class.
class MainActivity : AudioServiceActivity()
