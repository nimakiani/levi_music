# LEVI — Premium Android Music Player (Flutter)

## Run
```bash
bash setup.sh      # flutter create (android only) + overlay manifest/MainActivity + minSdk 24 + pub get + analyze
flutter test
flutter run        # real device recommended
```
Requires Flutter >= 3.27. Package versions in `pubspec.yaml` were written without network access:
if `pub get` reports a conflict, run `flutter pub upgrade --major-versions` and fix any renamed APIs.

## Architecture
`lib/core` (theme, services, widgets) · `lib/data` (models, SQLite) · `lib/features/*` (home, library, player,
playlists, search, equalizer, lyrics, settings, shell). State: Riverpod. Audio: `AuroraAudioHandler`
(audio_service + just_audio) is the single source of truth; the UI only reads its streams.
UI strings live in `lib/core/l10n/app_strings.dart`; English and Persian (فارسی) are supported and can be
switched from Settings → Appearance → Language. The choice is remembered and the layout switches to RTL.

## Honest limitations
- Verified with the current Flutter SDK: `flutter analyze`, `flutter test` and a debug Android build all pass.
- **Crossfade**: not implemented (just_audio cannot overlap tracks). Shown as unavailable in Settings. Gapless is always on.
- **Equalizer**: real Android `Equalizer` + `LoudnessEnhancer`; only available after a song has been loaded. Bass/Treble are offsets on the low/high bands. **Balance** not supported by these effects.
- **Lyrics**: sidecar `.lrc` next to the audio file is read when Android allows it (scoped storage on Android 11+ usually blocks it, and we deliberately avoid all-files access). Use "Import lyrics file" (stored in the app database) instead.
- **Queue order with shuffle**: the queue list shows original order; shuffled playback order is internal.
- **Audio output**: opens the system volume/output panel (Android 10+) or Bluetooth settings; there is no in-app device picker.
- **Pagination**: library is held in memory with lazy `ListView.builder` (fixed extents); no DB paging.
- Force-stop from Android settings stops playback by OS design.
