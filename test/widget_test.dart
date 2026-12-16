import 'package:bashraf/core/api/models.dart';
import 'package:bashraf/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clock formats minutes and seconds', () {
    expect(clock(const Duration(seconds: 9)), '0:09');
    expect(clock(const Duration(seconds: 183)), '3:03');
    expect(clock(const Duration(minutes: 61, seconds: 5)), '1:01:05');
  });

  test('longLength describes an album', () {
    expect(longLength(const Duration(minutes: 42)), '42 min');
    expect(longLength(const Duration(minutes: 64)), '1 hr 4 min');
  });

  test('a track parses Jamendo fields including its licence', () {
    final t = Track.fromJson({
      'id': 168,
      'name': "J'm'e FPM",
      'duration': 183,
      'artist_id': 7,
      'artist_name': 'TriFace',
      'album_id': 24,
      'album_name': 'Premiers Jets',
      'album_image': 'https://usercontent.jamendo.com?type=album&id=24&width=300&trackid=168',
      'audio': 'https://prod-1.storage.jamendo.com/?trackid=168&format=mp32',
      'shareurl': 'https://www.jamendo.com/track/168',
      'shorturl': 'https://jamen.do/t/168',
      'license_ccurl': 'http://creativecommons.org/licenses/by-nc-sa/2.0/',
      'musicinfo': {
        'vocalinstrumental': 'vocal',
        'tags': {'genres': ['rock'], 'vartags': ['energetic'], 'instruments': []},
      },
    });
    expect(t.name, "J'm'e FPM");
    expect(t.duration.inSeconds, 183);
    expect(t.licenseUrl, contains('by-nc-sa'));
    expect(t.genres, ['rock']);
    expect(t.moods, ['energetic']);
    expect(t.art(600), contains('width=600'));
  });
}
