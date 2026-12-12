# LEVI — Premium Android Music Player

LEVI is a local-first Android music player built with Flutter. It provides a polished dark interface, background playback, library management, playlists, favourites, search, lyrics, equaliser controls, and English/Persian localisation with RTL support.

## Highlights

- Flutter and Dart with Riverpod state management
- Background audio with `just_audio` and `audio_service`
- SQLite-backed local music library
- Playlists, favourites, recently played, and most-played views
- Search, lyrics, equaliser, settings, and localisation
- Layered architecture across `core`, `data`, and feature modules

## Screenshots

| Home | Now Playing | Library | Equalizer |
| --- | --- | --- | --- |
| ![Home](docs/screenshots/328_4_ekk6.jpg) | ![Now Playing](docs/screenshots/326_6_i6p4.jpg) | ![Library](docs/screenshots/325_7_bhld.jpg) | ![Equalizer](docs/screenshots/327_5_257z.jpg) |

## Technical Notes

## Run
```bash
bash setup.sh      # flutter create (android only) + overlay manifest/MainActivity + minSdk 24 + pub get + analyze
flutter test
flutter run        # real device recommended
```
Requires Flutter >= 3.27. Package versions in `pubspec.yaml` were written without network access:
