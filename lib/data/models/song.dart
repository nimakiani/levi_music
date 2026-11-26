import 'package:path/path.dart' as p;

import 'package:levi/core/l10n/app_strings.dart';

class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.durationMs,
    required this.path,
    required this.uri,
    required this.dateAdded,
    required this.size,
    required this.track,
    required this.genre,
    required this.folder,
    this.duplicate = false,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final int albumId;
  final int durationMs;
  final String path;
  final String uri;
  final int dateAdded; // seconds since epoch (MediaStore)
  final int size;
  final int track;
  final String genre;
  final String folder;
  final bool duplicate;

  Duration get duration => Duration(milliseconds: durationMs);

  String get format {
    final ext = p.extension(path.isNotEmpty ? path : title).replaceFirst('.', '');
    return ext.isEmpty ? 'AUDIO'.tr : ext.toUpperCase();
  }

  /// Average bitrate in kbit/s (size in bytes * 8 / duration in ms).
  int get bitrateKbps => durationMs <= 0 ? 0 : (size * 8 / durationMs).round();

  String get duplicateKey =>
      '${title.toLowerCase()}|${artist.toLowerCase()}|${(durationMs / 1000).round()}';

  Song copyWith({bool? duplicate}) => Song(
        id: id,
        title: title,
        artist: artist,
        album: album,
        albumId: albumId,
        durationMs: durationMs,
        path: path,
        uri: uri,
        dateAdded: dateAdded,
        size: size,
        track: track,
        genre: genre,
        folder: folder,
        duplicate: duplicate ?? this.duplicate,
      );

  static const supportedExtensions = {'mp3', 'flac', 'wav', 'aac', 'm4a', 'ogg', 'opus'};

  static String _clean(Object? v, String fallback) {
    final s = (v as String?)?.trim();
    return (s == null || s.isEmpty || s == '<unknown>') ? fallback : s;
  }

  /// Returns null for files that are not a supported audio format.
  static Song? fromScan(Map<String, dynamic> m) {
    final path = (m['path'] as String?) ?? '';
    final display = (m['displayName'] as String?) ?? '';
    final ext = p.extension(display.isNotEmpty ? display : path).replaceFirst('.', '').toLowerCase();
    if (!supportedExtensions.contains(ext)) return null;
    final rel = ((m['relativePath'] as String?) ?? '').replaceAll(RegExp(r'/+$'), '');
    final folder = path.isNotEmpty ? p.dirname(path) : rel;
    final title = _clean(m['title'],
        display.isNotEmpty ? p.basenameWithoutExtension(display) : 'Unknown title'.tr);
    return Song(
      id: (m['id'] as num).toInt(),
      title: title,
      artist: _clean(m['artist'], 'Unknown artist'.tr),
      album: _clean(m['album'], 'Unknown album'.tr),
      albumId: (m['albumId'] as num?)?.toInt() ?? 0,
      durationMs: (m['duration'] as num?)?.toInt() ?? 0,
      path: path,
      uri: m['uri'] as String,
      dateAdded: (m['dateAdded'] as num?)?.toInt() ?? 0,
      size: (m['size'] as num?)?.toInt() ?? 0,
      track: ((m['track'] as num?)?.toInt() ?? 0) % 1000,
      genre: _clean(m['genre'], 'Unknown genre'.tr),
      folder: folder.isEmpty ? 'Unknown folder'.tr : folder,
    );
  }

  Map<String, Object?> toDb() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'album_id': albumId,
        'duration': durationMs,
        'path': path,
        'uri': uri,
        'date_added': dateAdded,
        'size': size,
        'track': track,
        'genre': genre,
        'folder': folder,
        'dup': duplicate ? 1 : 0,
      };

  factory Song.fromDb(Map<String, Object?> r) => Song(
        id: r['id'] as int,
        title: r['title'] as String,
        artist: r['artist'] as String,
        album: r['album'] as String,
        albumId: r['album_id'] as int,
        durationMs: r['duration'] as int,
        path: r['path'] as String,
        uri: r['uri'] as String,
        dateAdded: r['date_added'] as int,
        size: r['size'] as int,
        track: r['track'] as int,
        genre: r['genre'] as String,
        folder: r['folder'] as String,
        duplicate: (r['dup'] as int) == 1,
      );
}
