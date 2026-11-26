import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/data/models/playlist.dart';

/// songId -> play statistics, kept in sync with the audio handler's play events.
class StatsNotifier extends Notifier<Map<int, SongStats>> {
  @override
  Map<int, SongStats> build() {
    final sub = ref.read(audioHandlerProvider).playedStream.listen((id) {
      final cur = state[id];
      state = {...state, id: SongStats((cur?.playCount ?? 0) + 1, DateTime.now().millisecondsSinceEpoch)};
    });
    ref.onDispose(sub.cancel);
    Future.microtask(() async => state = await ref.read(databaseProvider).allStats());
    return const {};
  }
}

final statsProvider = NotifierProvider<StatsNotifier, Map<int, SongStats>>(StatsNotifier.new);

/// songId -> time added. One source of truth, so every screen shows the same state.
class FavoritesNotifier extends Notifier<Map<int, int>> {
  @override
  Map<int, int> build() {
    Future.microtask(() async => state = await ref.read(databaseProvider).allFavorites());
    return const {};
  }

  Future<void> toggle(int id) async {
    final db = ref.read(databaseProvider);
    if (state.containsKey(id)) {
      state = Map.of(state)..remove(id);
      await db.removeFavorite(id);
    } else {
      final now = DateTime.now().millisecondsSinceEpoch;
      state = {id: now, ...state};
      await db.addFavorite(id, now);
    }
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Map<int, int>>(FavoritesNotifier.new);

class PlaylistsNotifier extends Notifier<List<PlaylistInfo>> {
  @override
  List<PlaylistInfo> build() {
    Future.microtask(reload);
    return const [];
  }

  Future<void> reload() async => state = await ref.read(databaseProvider).playlists();

  Future<int> create(String name, {List<int> songIds = const []}) async {
    final db = ref.read(databaseProvider);
    final id = await db.createPlaylist(name.trim());
    if (songIds.isNotEmpty) await db.addToPlaylist(id, songIds);
    await reload();
    return id;
  }

  Future<void> rename(int id, String name) async {
    await ref.read(databaseProvider).renamePlaylist(id, name.trim());
    await reload();
  }

  Future<void> delete(PlaylistInfo info) async {
    await ref.read(databaseProvider).deletePlaylist(info.id);
    final cover = info.coverPath;
    if (cover != null) {
      try {
        await File(cover).delete();
      } catch (_) {}
    }
    await reload();
  }

  /// Returns the number of songs that were actually added (duplicates are skipped).
  Future<int> addSongs(int id, List<int> songIds) async {
    final n = await ref.read(databaseProvider).addToPlaylist(id, songIds);
    ref.invalidate(playlistTrackIdsProvider(id));
    await reload();
    return n;
  }

  Future<void> setOrder(int id, List<int> songIds) async {
    await ref.read(databaseProvider).setPlaylistOrder(id, songIds);
    ref.invalidate(playlistTrackIdsProvider(id));
    await reload();
  }

  Future<void> pickCover(PlaylistInfo info) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final src = files.single.path;
    if (src == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final dest = p.join(dir.path, 'playlist_${info.id}_${DateTime.now().millisecondsSinceEpoch}${p.extension(src)}');
    await File(src).copy(dest);
    final old = info.coverPath;
    await ref.read(databaseProvider).setPlaylistCover(info.id, dest);
    if (old != null) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    await reload();
  }
}

final playlistsProvider =
    NotifierProvider<PlaylistsNotifier, List<PlaylistInfo>>(PlaylistsNotifier.new);

final playlistTrackIdsProvider = FutureProvider.autoDispose.family<List<int>, int>(
    (ref, id) => ref.watch(databaseProvider).playlistSongIds(id));
