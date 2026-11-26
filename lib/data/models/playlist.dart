class PlaylistInfo {
  const PlaylistInfo({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.count,
    required this.durationMs,
    this.coverSongId,
    this.coverPath,
  });

  final int id;
  final String name;
  final int createdAt;
  final int count;
  final int durationMs;
  final int? coverSongId;
  final String? coverPath;

  Duration get duration => Duration(milliseconds: durationMs);

  factory PlaylistInfo.fromDb(Map<String, Object?> r) => PlaylistInfo(
        id: r['id'] as int,
        name: r['name'] as String,
        createdAt: r['created_at'] as int,
        count: (r['cnt'] as int?) ?? 0,
        durationMs: ((r['dur'] as num?) ?? 0).toInt(),
        coverSongId: r['cover_song'] as int?,
        coverPath: r['cover_path'] as String?,
      );
}

class SongStats {
  const SongStats(this.playCount, this.lastPlayed);
  final int playCount;
  final int lastPlayed; // millis since epoch
}
