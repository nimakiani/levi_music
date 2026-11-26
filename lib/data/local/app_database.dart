import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:levi/data/models/playlist.dart';
import 'package:levi/data/models/song.dart';

/// Local SQLite storage. Music files are never copied: only metadata, URIs and user data.
class AppDatabase {
  AppDatabase._(this._db);
  final Database _db;

  static Future<AppDatabase> open() async {
    final path = p.join(await getDatabasesPath(), 'aurora.db');
    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, v) async {
        await db.execute('''CREATE TABLE songs(
          id INTEGER PRIMARY KEY, title TEXT NOT NULL, artist TEXT NOT NULL, album TEXT NOT NULL,
          album_id INTEGER NOT NULL, duration INTEGER NOT NULL, path TEXT NOT NULL, uri TEXT NOT NULL,
          date_added INTEGER NOT NULL, size INTEGER NOT NULL, track INTEGER NOT NULL,
          genre TEXT NOT NULL, folder TEXT NOT NULL, dup INTEGER NOT NULL DEFAULT 0)''');
        await db.execute(
            'CREATE TABLE favorites(song_id INTEGER PRIMARY KEY, added_at INTEGER NOT NULL)');
        await db.execute('''CREATE TABLE stats(
          song_id INTEGER PRIMARY KEY, play_count INTEGER NOT NULL DEFAULT 0,
          last_played INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE playlists(
          id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
          created_at INTEGER NOT NULL, cover_path TEXT)''');
        await db.execute('''CREATE TABLE playlist_items(
          id INTEGER PRIMARY KEY AUTOINCREMENT, playlist_id INTEGER NOT NULL,
          song_id INTEGER NOT NULL, position INTEGER NOT NULL,
          FOREIGN KEY(playlist_id) REFERENCES playlists(id) ON DELETE CASCADE)''');
        await db.execute(
            'CREATE INDEX idx_playlist_items ON playlist_items(playlist_id, position)');
        await db.execute('CREATE TABLE lyrics(song_id INTEGER PRIMARY KEY, content TEXT NOT NULL)');
      },
    );
    return AppDatabase._(db);
  }

  // ---- library -----------------------------------------------------------
  Future<List<Song>> allSongs() async =>
      (await _db.query('songs')).map(Song.fromDb).toList();

  Future<void> replaceSongs(List<Song> songs) async {
    await _db.transaction((txn) async {
      await txn.delete('songs');
      final batch = txn.batch();
      for (final s in songs) {
        batch.insert('songs', s.toDb(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Returns songs in the order of [ids]; unknown ids are skipped.
  Future<List<Song>> songsByIds(List<int> ids) async {
    final found = <int, Song>{};
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      final rows = await _db.query('songs',
          where: 'id IN (${List.filled(chunk.length, '?').join(',')})', whereArgs: chunk);
      for (final r in rows) {
        final s = Song.fromDb(r);
        found[s.id] = s;
      }
    }
    return [for (final id in ids) if (found[id] != null) found[id]!];
  }

  // ---- favorites ---------------------------------------------------------
  Future<Map<int, int>> allFavorites() async {
    final rows = await _db.query('favorites', orderBy: 'added_at DESC');
    return {for (final r in rows) r['song_id'] as int: r['added_at'] as int};
  }

  Future<void> addFavorite(int id, int at) => _db.insert(
      'favorites', {'song_id': id, 'added_at': at},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> removeFavorite(int id) =>
      _db.delete('favorites', where: 'song_id = ?', whereArgs: [id]);

  // ---- stats -------------------------------------------------------------
  Future<Map<int, SongStats>> allStats() async {
    final rows = await _db.query('stats');
    return {
      for (final r in rows)
        r['song_id'] as int: SongStats(r['play_count'] as int, r['last_played'] as int)
    };
  }

  Future<void> incrementPlay(int id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.insert('stats', {'song_id': id, 'play_count': 0, 'last_played': 0},
          conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.rawUpdate(
          'UPDATE stats SET play_count = play_count + 1, last_played = ? WHERE song_id = ?',
          [now, id]);
    });
  }

  // ---- playlists ---------------------------------------------------------
  Future<List<PlaylistInfo>> playlists() async {
    final rows = await _db.rawQuery('''
      SELECT p.id, p.name, p.created_at, p.cover_path,
             COUNT(s.id) AS cnt, COALESCE(SUM(s.duration), 0) AS dur,
             (SELECT song_id FROM playlist_items WHERE playlist_id = p.id ORDER BY position LIMIT 1) AS cover_song
      FROM playlists p
      LEFT JOIN playlist_items i ON i.playlist_id = p.id
      LEFT JOIN songs s ON s.id = i.song_id
      GROUP BY p.id ORDER BY p.created_at DESC''');
    return rows.map(PlaylistInfo.fromDb).toList();
  }

  Future<int> createPlaylist(String name) => _db.insert(
      'playlists', {'name': name, 'created_at': DateTime.now().millisecondsSinceEpoch});

  Future<void> renamePlaylist(int id, String name) =>
      _db.update('playlists', {'name': name}, where: 'id = ?', whereArgs: [id]);

  Future<void> setPlaylistCover(int id, String? path) =>
      _db.update('playlists', {'cover_path': path}, where: 'id = ?', whereArgs: [id]);

  Future<void> deletePlaylist(int id) =>
      _db.delete('playlists', where: 'id = ?', whereArgs: [id]);

  Future<List<int>> playlistSongIds(int id) async {
    final rows = await _db.query('playlist_items',
        columns: ['song_id'], where: 'playlist_id = ?', whereArgs: [id], orderBy: 'position');
    return [for (final r in rows) r['song_id'] as int];
  }

  /// Appends songs that are not already in the playlist. Returns how many were added.
  Future<int> addToPlaylist(int id, List<int> songIds) async {
    final existing = (await playlistSongIds(id)).toSet();
    final fresh = <int>[];
    for (final s in songIds) {
      if (existing.add(s)) fresh.add(s);
    }
    if (fresh.isEmpty) return 0;
    final max = Sqflite.firstIntValue(await _db
            .rawQuery('SELECT MAX(position) FROM playlist_items WHERE playlist_id = ?', [id])) ??
        -1;
    final batch = _db.batch();
    for (var i = 0; i < fresh.length; i++) {
      batch.insert('playlist_items',
          {'playlist_id': id, 'song_id': fresh[i], 'position': max + 1 + i});
    }
    await batch.commit(noResult: true);
    return fresh.length;
  }

  Future<void> setPlaylistOrder(int id, List<int> songIds) async {
    await _db.transaction((txn) async {
      await txn.delete('playlist_items', where: 'playlist_id = ?', whereArgs: [id]);
      final batch = txn.batch();
      for (var i = 0; i < songIds.length; i++) {
        batch.insert('playlist_items', {'playlist_id': id, 'song_id': songIds[i], 'position': i});
      }
      await batch.commit(noResult: true);
    });
  }

  // ---- lyrics ------------------------------------------------------------
  Future<String?> getLyrics(int songId) async {
    final rows = await _db.query('lyrics', where: 'song_id = ?', whereArgs: [songId]);
    return rows.isEmpty ? null : rows.first['content'] as String;
  }

  Future<void> setLyrics(int songId, String content) => _db.insert(
      'lyrics', {'song_id': songId, 'content': content},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteLyrics(int songId) =>
      _db.delete('lyrics', where: 'song_id = ?', whereArgs: [songId]);
}
