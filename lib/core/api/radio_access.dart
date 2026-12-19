/// Which stations may be reached at all, and how.
///
/// A station is tried at its secure address first. A plain http address is
/// used only for the hosts that publish nothing else: those are the
/// domain-scoped exceptions in android/app/src/main/res/xml/network_security_config.xml,
/// and the two lists are generated from the same sweep of the directory.
/// A station whose host is not on the list and has no secure address is not
/// played at all: the player says it is unavailable rather than opening a
/// stream the phone will refuse.
class RadioAccess {
  RadioAccess._();

  /// Hosts that answer only on plain http. Kept in step with the network
  /// security config by tools/radio_hosts.py.
  static const plainOnlyHosts = <String>{
    '104.7.66.64',
    '109.169.15.21',
    '178.32.146.187',
    '192.99.170.8',
    '198.244.189.86',
    '45.63.116.205',
    '66.248.205.220',
    '66.45.232.132',
    '79.120.39.202',
    'andromeda.shoutca.st',
    'audiostreaming.itworkscdn.com',
    'dione.shoutca.st',
    'hyades.shoutca.st',
    'live.mp3quran.net',
    'n0e.radiojar.com',
    'nap.casthost.net',
    'ormanland.no-ip.info',
    'procyon.shoutca.st',
    'proxima.shoutca.st',
    'radio.mosaiquefm.net',
    'rtstream.tanitweb.com',
    's10.voscast.com',
    's3.voscast.com',
    'stream.radios-arra.fr',
    'streaming.knoozfm.net',
    'streaming2.toutech.net',
    'usa3.fastcast4u.com',
    'voiceofislam.appsunder.com',
    'www.quran-radio.org',
  };

  /// The addresses to try, in order. Secure first, always. A plain address is
  /// offered only for a host on the exception list; any other plain address is
  /// tried over https alone, and if that fails the station is unavailable.
  static List<String> candidates(String url) {
    if (url.isEmpty) return const [];
    final uri = Uri.tryParse(url);
    if (uri == null) return const [];
    if (uri.scheme != 'http') return [url];
    final secure = 'https://${url.substring('http://'.length)}';
    if (plainOnlyHosts.contains(uri.host)) return [secure, url];
    return [secure];
  }

  static bool isPlainOnly(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'http' && plainOnlyHosts.contains(uri.host);
  }

  /// A plain address whose host has no exception: only https is tried, so if
  /// that fails there is no route at all.
  static bool hasNoFallback(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'http' && !plainOnlyHosts.contains(uri.host);
  }
}
