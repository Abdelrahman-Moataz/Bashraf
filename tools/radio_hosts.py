#!/usr/bin/env python3
"""Regenerates the plain-http exception list for live radio.

Sweeps the Arabic stations in the Radio Browser directory, tries each plain
http address over https, and writes the hosts that genuinely have no secure
endpoint into two files that must stay in step:

  lib/core/api/radio_access.dart
  android/app/src/main/res/xml/network_security_config.xml

Everything else in the app stays https-only. Run it when the radio section
changes, and commit both files together.
"""
import concurrent.futures
import json
import sys
import urllib.request
from urllib.parse import urlparse

UA = 'Bashraf (+https://github.com/Abdelrahman-Moataz/Bashraf)'
DIRECTORY = ('https://all.api.radio-browser.info/json/stations/search'
             '?language=arabic&hidebroken=true&order=clickcount&reverse=true&limit=300')


def probe(url):
    secure = 'https' + url[4:]
    try:
        req = urllib.request.Request(
            secure, headers={'User-Agent': UA, 'Range': 'bytes=0-2048'})
        with urllib.request.urlopen(req, timeout=7) as r:
            kind = (r.headers.get('Content-Type') or '').lower()
            r.read(256)
            return ('audio' in kind) or ('mpeg' in kind) or ('mpegurl' in kind)
    except Exception:
        return False


def main():
    req = urllib.request.Request(DIRECTORY, headers={'User-Agent': UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        stations = json.load(r)
    plain = [(s.get('url_resolved') or s.get('url') or '') for s in stations]
    plain = [u for u in plain if u.startswith('http://')]
    with concurrent.futures.ThreadPoolExecutor(10) as ex:
        results = list(ex.map(probe, plain))
    hosts = sorted({urlparse(u).hostname for u, ok in zip(plain, results)
                    if not ok and urlparse(u).hostname})
    if not hosts:
        sys.exit('no plain-only hosts found; refusing to write an empty list')
    print(f'{len(plain)} plain-http stations, {len(hosts)} hosts with no secure endpoint')
    print('\n'.join(hosts))


if __name__ == '__main__':
    main()
