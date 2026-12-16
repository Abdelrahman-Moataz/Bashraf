import 'package:flutter_test/flutter_test.dart';
import 'package:bashraf/core/api/audius.dart';

void main() {
  group('Arabic query normalisation', () {
    test('the two spellings of the same word become one query', () {
      // حبيبى (alef maqsura) and حبيبي (yaa) are the same word, typed two ways.
      expect(Audius.normalise('حبيبى'), Audius.normalise('حبيبي'));
      expect(Audius.normalise('حبيبى'), 'حبيبي');
    });

    test('tashkeel and tatweel are removed', () {
      expect(Audius.normalise('حَبِيبِي'), 'حبيبي');
      expect(Audius.normalise('حـــبيبي'), 'حبيبي');
    });

    test('alef forms and taa marbuta are unified', () {
      expect(Audius.normalise('أغنية'), 'اغنيه');
      expect(Audius.normalise('إحساس'), 'احساس');
      expect(Audius.normalise('آلة'), 'اله');
    });

    test('hamza carriers become their plain letters', () {
      expect(Audius.normalise('مؤنس'), 'مونس');
      expect(Audius.normalise('سائل'), 'سايل');
    });

    test('Latin text is left alone and trimmed', () {
      expect(Audius.normalise('  Habibi  '), 'Habibi');
    });

    test('a normalised query is never empty for a real one', () {
      expect(Audius.normalise('عربي').isNotEmpty, isTrue);
    });
  });
}
