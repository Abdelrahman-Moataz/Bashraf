import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The real device filesystem.
abstract class LocalFiles {
  factory LocalFiles() => LocalFilesIo();

  Future<String> downloadsPath(String name);
  Future<bool> exists(String path);
  Future<int> size(String path);
  Future<void> move(String from, String to);
  Future<void> delete(String path);
}

class LocalFilesIo implements LocalFiles {
  LocalFilesIo({this.root});

  /// Overridden by tests with a temporary folder.
  final String? root;

  Future<String> _dir() async {
    final base = root ?? (await getApplicationDocumentsDirectory()).path;
    final d = Directory('$base/downloads');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  @override
  Future<String> downloadsPath(String name) async => '${await _dir()}/$name';

  @override
  Future<bool> exists(String path) => File(path).exists();

  @override
  Future<int> size(String path) async =>
      await File(path).exists() ? File(path).length() : 0;

  @override
  Future<void> move(String from, String to) async {
    final f = File(from);
    if (await f.exists()) await f.rename(to);
  }

  @override
  Future<void> delete(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }
}
