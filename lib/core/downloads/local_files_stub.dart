/// The browser build. There is nowhere to keep a track offline here, and the
/// interface says that plainly instead of failing in a way that looks broken.
abstract class LocalFiles {
  factory LocalFiles() => LocalFilesUnsupported();

  Future<String> downloadsPath(String name);
  Future<bool> exists(String path);
  Future<int> size(String path);
  Future<void> move(String from, String to);
  Future<void> delete(String path);
}

class DownloadsUnsupported implements Exception {
  const DownloadsUnsupported();
  @override
  String toString() => 'Downloads need the Android build.';
}

class LocalFilesUnsupported implements LocalFiles {
  @override
  Future<String> downloadsPath(String name) async => throw const DownloadsUnsupported();
  @override
  Future<bool> exists(String path) async => false;
  @override
  Future<int> size(String path) async => 0;
  @override
  Future<void> move(String from, String to) async => throw const DownloadsUnsupported();
  @override
  Future<void> delete(String path) async {}
}
