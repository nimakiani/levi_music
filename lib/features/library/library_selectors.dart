import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/library/user_data.dart';
import 'package:levi/features/settings/settings_provider.dart';

class SongGroup {
  const SongGroup({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.songs,
    required this.coverSongId,
  });
  final String key;
  final String title;
  final String subtitle;
  final List<Song> songs;
  final int coverSongId;
}

/// Songs shown across the app: duplicates, excluded folders and too-short tracks removed.
final visibleSongsProvider = Provider<List<Song>>((ref) {
  final all = ref.watch(libraryProvider.select((s) => s.songs));
  final settings = ref.watch(settingsProvider);
  final excluded = settings.excluded.toSet();
  final minMs = settings.minDurationSec * 1000;
  final list = [
    for (final s in all)
      if (!s.duplicate && s.durationMs >= minMs && !excluded.contains(s.folder)) s
  ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  return list;
});

final songsByIdProvider = Provider<Map<int, Song>>(
    (ref) => {for (final s in ref.watch(libraryProvider.select((s) => s.songs))) s.id: s});

final recentlyAddedProvider = Provider<List<Song>>((ref) {
  final list = [...ref.watch(visibleSongsProvider)]
    ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
  return list.take(60).toList();
});

final recentlyPlayedProvider = Provider<List<Song>>((ref) {
  final stats = ref.watch(statsProvider);
  final byId = ref.watch(songsByIdProvider);
  final ids = stats.entries.where((e) => e.value.lastPlayed > 0).toList()
    ..sort((a, b) => b.value.lastPlayed.compareTo(a.value.lastPlayed));
  return [for (final e in ids.take(60)) if (byId[e.key] != null) byId[e.key]!];
});

final mostPlayedProvider = Provider<List<Song>>((ref) {
  final stats = ref.watch(statsProvider);
  final byId = ref.watch(songsByIdProvider);
  final ids = stats.entries.where((e) => e.value.playCount > 0).toList()
    ..sort((a, b) => b.value.playCount.compareTo(a.value.playCount));
  return [for (final e in ids.take(60)) if (byId[e.key] != null) byId[e.key]!];
});

final favoriteSongsProvider = Provider<List<Song>>((ref) {
  final favs = ref.watch(favoritesProvider);
  final byId = ref.watch(songsByIdProvider);
  return [for (final id in favs.keys) if (byId[id] != null) byId[id]!];
});

/// "Made for you": built only from local history. Takes the artists you play/favourite
/// most and suggests their songs you have played the least.
final madeForYouProvider = Provider<List<Song>>((ref) {
  final stats = ref.watch(statsProvider);
  final favs = ref.watch(favoritesProvider);
  final songs = ref.watch(visibleSongsProvider);
  final byId = ref.watch(songsByIdProvider);
  final weight = <String, int>{};
  stats.forEach((id, st) {
    final s = byId[id];
    if (s != null) weight[s.artist] = (weight[s.artist] ?? 0) + st.playCount;
  });
  for (final id in favs.keys) {
    final s = byId[id];
    if (s != null) weight[s.artist] = (weight[s.artist] ?? 0) + 3;
  }
  weight.remove('Unknown artist');
  if (weight.isEmpty) return const [];
  final top = (weight.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
      .take(3)
      .map((e) => e.key)
      .toSet();
  final candidates = songs.where((s) => top.contains(s.artist)).toList()
    ..sort((a, b) => (stats[a.id]?.playCount ?? 0).compareTo(stats[b.id]?.playCount ?? 0));
  return candidates.take(20).toList();
});

List<SongGroup> _group(
  List<Song> songs, {
  required String Function(Song) keyOf,
  required String Function(Song) titleOf,
  required String Function(List<Song>) subtitleOf,
  bool byTrack = false,
}) {
  final map = <String, List<Song>>{};
  for (final s in songs) {
    map.putIfAbsent(keyOf(s), () => []).add(s);
  }
  final groups = map.entries.map((e) {
    final list = e.value;
    if (byTrack) list.sort((a, b) => a.track.compareTo(b.track));
    return SongGroup(
        key: e.key,
        title: titleOf(list.first),
        subtitle: subtitleOf(list),
        songs: list,
        coverSongId: list.first.id);
  }).toList()
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  return groups;
}

String _count(List<Song> l) => l.length == 1 ? '1 song'.tr : '{count} songs'.tr.replaceAll('{count}', '${l.length}');

final albumsProvider = Provider<List<SongGroup>>((ref) => _group(ref.watch(visibleSongsProvider),
    keyOf: (s) => '${s.albumId}|${s.album}',
    titleOf: (s) => s.album,
    subtitleOf: (l) => l.first.artist,
    byTrack: true));

final artistsProvider = Provider<List<SongGroup>>((ref) => _group(ref.watch(visibleSongsProvider),
    keyOf: (s) => s.artist, titleOf: (s) => s.artist, subtitleOf: _count));

final genresProvider = Provider<List<SongGroup>>((ref) => _group(ref.watch(visibleSongsProvider),
    keyOf: (s) => s.genre, titleOf: (s) => s.genre, subtitleOf: _count));

final foldersProvider = Provider<List<SongGroup>>((ref) => _group(ref.watch(visibleSongsProvider),
    keyOf: (s) => s.folder, titleOf: (s) => p.basename(s.folder), subtitleOf: (l) => '${_count(l)} · ${l.first.folder}'));

/// Every folder in the library (including excluded ones) for the "Excluded folders" setting.
final allFoldersProvider = Provider<List<SongGroup>>((ref) => _group(
    ref.watch(libraryProvider.select((s) => s.songs)).where((s) => !s.duplicate).toList(),
    keyOf: (s) => s.folder,
    titleOf: (s) => s.folder,
    subtitleOf: _count));
