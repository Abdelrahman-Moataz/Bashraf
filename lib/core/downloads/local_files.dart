/// File work behind an interface, so the store itself never imports dart:io
/// and the web build still compiles. The browser build has no place to put a
/// downloaded track, and says so rather than pretending.
export 'local_files_io.dart' if (dart.library.html) 'local_files_stub.dart';
