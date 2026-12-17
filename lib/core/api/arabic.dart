/// Arabic queries, widened so they find Arabic songs.
///
/// Two things go wrong with an Arabic search on a catalogue built by
/// transliteration. The same name is spelled several ways (أ إ آ ا, ة ه, ى ي),
/// and most Arabic artists are indexed under a Latin spelling. This turns one
/// query into the few spellings that actually match, and knows the Latin name
/// of the artists people search for.
class Arabic {
  const Arabic._();

  /// Diacritics, tatweel and the alef/ta-marbuta/ya variants folded together.
  static String normalize(String input) {
    var s = input;
    s = s.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
    s = s.replaceAll(RegExp('[أإآ]'), 'ا');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  static bool hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

  /// The Arabic names people type, and the Latin spelling the catalogues use.
  /// Only names that are actually searchable are here: a long list of artists
  /// the catalogue has never heard of would be a promise the app cannot keep.
  static const Map<String, String> latin = {
    'فيروز': 'fairuz',
    'أم كلثوم': 'umm kulthum',
    'ام كلثوم': 'umm kulthum',
    'عبد الحليم': 'abdel halim',
    'عمرو دياب': 'amr diab',
    'نانسي عجرم': 'nancy ajram',
    'كاظم الساهر': 'kadim al sahir',
    'محمد منير': 'mohamed mounir',
    'وردة': 'warda',
    'صباح': 'sabah',
    'راشد الماجد': 'rashed al majed',
    'محمد عبده': 'mohammed abdo',
    'طلال مداح': 'talal maddah',
    'ماجدة الرومي': 'majida el roumi',
    'شيرين': 'sherine',
    'إليسا': 'elissa',
    'اليسا': 'elissa',
    'وائل كفوري': 'wael kfoury',
    'راغب علامة': 'ragheb alama',
    'نجوى كرم': 'nawal al zoghbi',
    'مروان خوري': 'marwan khoury',
    'تامر حسني': 'tamer hosny',
    'محمد حماقي': 'mohamed hamaki',
    'حمزة نمرة': 'hamza namira',
    'كايروكي': 'cairokee',
    'مسار إجباري': 'masar egbari',
    'ويجز': 'wegz',
    'مروان بابلو': 'marwan pablo',
    'أبو': 'abyusif',
    'طرب': 'tarab',
    'عربي': 'arabic',
    'موسيقى': 'arabic music',
    'راب عربي': 'arabic rap',
    'حبيبي': 'habibi',
  };

  /// Every spelling worth asking the catalogue for, the query itself first.
  static List<String> variants(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final out = <String>{q};
    if (!hasArabic(q)) {
      // A Latin query: also try the Arabic name, if this is an artist we know.
      final arabic = latin.entries
          .where((e) => e.value.toLowerCase() == q.toLowerCase())
          .map((e) => e.key)
          .take(1);
      out.addAll(arabic);
      return out.toList();
    }
    final n = normalize(q);
    if (n.isNotEmpty) out.add(n);
    final latinName = latin[q] ?? latin[n];
    if (latinName != null) out.add(latinName);
    return out.toList();
  }
}
