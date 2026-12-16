# Bashraf

A music player for Android, built to feel like a printed record catalogue rather than
a feed: warm ink and paper, one brass accent, hairline rules, numbered sections, and
artwork that travels from the row you touched into the player plate and back into the
strip.

## What it does

- Browse by genre and mood, drawn from the catalogue's own tags.
- Album, artist and genre pages, all playable.
- Search that answers as you type, across tracks, albums and artists, with stale
  answers dropped so a slow reply cannot overwrite a newer one.
- A full player: queue you can reorder, seek, next and previous, a tick ruler at a
  tenth of the track, time remaining, and what is coming next.
- Lock-screen, notification and headphone controls through Android's media session.
- A library kept on the device: liked tracks, lists, recently played, and the place
  you stopped, all restored when you open the app again.
- Downloads: a track kept from its menu is written to the phone as a real file, and
  playback plays that file, so a kept track plays with the network off.
- One data setting, in the library: *Best available* (lossless FLAC where the track
  has it) or *Save data* (MP3 at 128 kbps). It governs both the stream and what is
  saved. The player names the format that is actually streaming.
- A credit line and a colophon page for every track: artist, source, licence,
  catalogue id, and a link back to the track.

## Where the music comes from

Every track is streamed from [Jamendo](https://www.jamendo.com), a catalogue of music
that artists publish under Creative Commons licences. Bashraf does not host audio and
does not bypass any licence: it asks Jamendo for tracks, plays what the artist shared,
and shows the licence of the track that is playing.

Each track's licence is shown on the player and set out in full on its colophon page,
along with the artist's name, the source and a link back to the track on Jamendo.
If you reuse anything you hear here, the licence on that track is what applies.

Bashraf needs its own Jamendo client id to talk to the catalogue. It is not in this
repository, and it is not written into the source: pass it at build time.

```
flutter build apk --release --dart-define=JAMENDO_CLIENT_ID=your_client_id
```

## Running it

Flutter 3.50 or newer. The Android build needs a JDK 17 and the Android SDK.

```
flutter pub get
flutter run --dart-define=JAMENDO_CLIENT_ID=your_client_id
```

A web build also runs, for development:

```
flutter build web --release --dart-define=JAMENDO_CLIENT_ID=your_client_id
```

The web build is not a target: browsers block the catalogue's images and audio across
origins, so the web version needs a small proxy before it is worth shipping.

## Layout

```
lib/
  core/
    api/        Jamendo client and models
    art/        palette sampled from the cover art
    design/     colours, type scale, motion tokens
    library/    the on-device library: likes, lists, history, resume
    player/     audio_service handler and the player controller
  features/     browse, search, library, album, artist, genre
  ui/           the shared parts: rules, plates, rows, the player, the sheets
```

## Releases

Test builds are published as releases on this repository, with the arm64 APK
attached. They are debug-signed for testing: a build signed with a different key
later will not install over them without removing the old one first.

## Licence

The application code is his. The music is not: it belongs to the artists who published
it, under the licence shown on each track.
