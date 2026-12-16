import 'dart:io';
import 'dart:typed_data';

import 'package:bashraf/core/api/models.dart';
import 'package:bashraf/core/downloads/downloads.dart';
import 'package:bashraf/core/downloads/local_files_io.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Track track({String id = '1593988'}) => Track(
      id: id,
      name: 'Lofi Chillout Hip Hop Beat',
      duration: const Duration(seconds: 149),
      artistId: '1',
      artistName: 'Joystock',
      albumId: '2',
      albumName: 'Lofi',
      image: '',
      audio: 'https://example.test/track?id=$id&format=flac',
      shareUrl: 'https://www.jamendo.com/track/$id',
      shortUrl: '',
      licenseUrl: 'https://creativecommons.org/licenses/by-nc-nd/3.0/',
      position: 1,
      releaseDate: '2018-11-22',
      genres: const ['lofi'],
      moods: const ['calm'],
      instruments: const [],
      vocal: 'instrumental',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  late Directory tmp;
  late DownloadStore store;
  late Dio dio;
  final served = <String, List<int>>{};

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('bashraf-dl');
    served.clear();
    dio = Dio();
    dio.httpClientAdapter = _FakeAdapter(served);
    store = DownloadStore(files: LocalFilesIo(root: tmp.path), dio: dio);
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('a finished download is a real file, and the store points at it', () async {
    await store.download(track());
    final s = store.stateOf('1593988');
    expect(s.status, DownloadStatus.done);
    expect(store.isOnDevice('1593988'), isTrue);
    final f = File(store.localPath('1593988')!);
    expect(await f.exists(), isTrue);
    expect((await f.readAsBytes()).length, 1024);
    expect(f.path.endsWith('.flac'), isTrue);
    expect(s.quality, 'FLAC');
    // no leftover half file
    final leftovers = Directory('${tmp.path}/downloads')
        .listSync()
        .where((e) => e.path.endsWith('.part'));
    expect(leftovers, isEmpty);
  });

  test('a track without a lossless copy is saved as mp3', () async {
    final t = Track(
      id: '42',
      name: 'Plain',
      duration: const Duration(seconds: 60),
      artistId: '1',
      artistName: 'A',
      albumId: '2',
      albumName: 'B',
      image: '',
      audio: 'https://example.test/track?id=42&format=mp32',
      shareUrl: '',
      shortUrl: '',
      licenseUrl: '',
      position: 1,
      releaseDate: '',
      genres: const [],
      moods: const [],
      instruments: const [],
      vocal: '',
    );
    await store.download(t);
    expect(store.stateOf('42').status, DownloadStatus.done);
    expect(store.localPath('42')!.endsWith('.mp3'), isTrue);
    expect(store.stateOf('42').quality, 'MP3 128');
  });

  test('a failed download leaves no file and says so', () async {
    final bad = Track(
      id: 'bad',
      name: 'Bad',
      duration: Duration.zero,
      artistId: '1',
      artistName: 'A',
      albumId: '2',
      albumName: 'B',
      image: '',
      audio: 'https://example.test/fail?id=bad&format=flac',
      shareUrl: '',
      shortUrl: '',
      licenseUrl: '',
      position: 1,
      releaseDate: '',
      genres: const [],
      moods: const [],
      instruments: const [],
      vocal: '',
    );
    await store.download(bad);
    expect(store.stateOf('bad').status, DownloadStatus.failed);
    expect(store.localPath('bad'), isNull);
    final dir = Directory('${tmp.path}/downloads');
    expect(dir.existsSync() ? dir.listSync() : <FileSystemEntity>[], isEmpty);
  });

  test('removing a download deletes the file and forgets it', () async {
    await store.download(track());
    final path = store.localPath('1593988')!;
    await store.remove('1593988');
    expect(store.isOnDevice('1593988'), isFalse);
    expect(await File(path).exists(), isFalse);
  });

  test('a fresh store finds what is already on disk', () async {
    await store.download(track());
    final again = DownloadStore(files: LocalFilesIo(root: tmp.path), dio: dio);
    await again.load();
    expect(again.isOnDevice('1593988'), isTrue);
  });
}

/// Serves 1 KiB of bytes, and refuses anything with "fail" in the URL.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.served);
  final Map<String, List<int>> served;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.toString().contains('fail')) {
      throw DioException(requestOptions: options, message: 'no such track');
    }
    final bytes = List<int>.filled(1024, 7);
    return ResponseBody.fromBytes(bytes, 200, headers: {
      Headers.contentLengthHeader: ['1024'],
    });
  }

  @override
  void close({bool force = false}) {}
}
