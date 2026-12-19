import 'package:flutter_test/flutter_test.dart';
import 'package:bashraf/core/api/radio_access.dart';

void main() {
  // The station he actually tried: listed as plain http, answers on https.
  const quran = 'http://n12.radiojar.com/8s5u5tpdtwzuv?rj-tok=x&rj-ttl=5';
  // A host that publishes only plain http, and is on the exception list.
  const mosaique = 'http://radio.mosaiquefm.net:8000/mosalive';

  test('a plain address with a secure endpoint is tried over https first', () {
    expect(RadioAccess.candidates(quran).first, startsWith('https://'));
    expect(RadioAccess.candidates(quran).length, 1);
    expect(RadioAccess.hasNoFallback(quran), isTrue);
  });

  test('a host that only speaks plain http falls back, because it is listed', () {
    final c = RadioAccess.candidates(mosaique);
    expect(c.length, 2);
    expect(c.first, startsWith('https://'));
    expect(c.last, mosaique);
    expect(RadioAccess.isPlainOnly(mosaique), isTrue);
  });

  test('a plain address from an unknown host is tried over https only', () {
    const unknown = 'http://stream.example-unknown-host.test/live.mp3';
    expect(RadioAccess.candidates(unknown),
        ['https://stream.example-unknown-host.test/live.mp3']);
    expect(RadioAccess.hasNoFallback(unknown), isTrue);
  });

  test('a secure address is used as it is', () {
    const secure = 'https://stream.example.test/live.mp3';
    expect(RadioAccess.candidates(secure), [secure]);
    expect(RadioAccess.hasNoFallback(secure), isFalse);
  });
}
