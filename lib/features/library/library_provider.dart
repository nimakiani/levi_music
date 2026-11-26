import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/data/models/song.dart';

enum LibraryPermission { unknown, granted, denied, permanentlyDenied }

@immutable
class LibraryState {
  const LibraryState({
    this.songs = const [],
    this.loading = true,
    this.scanning = false,
    this.permission = LibraryPermission.unknown,
    this.error,
  });

  final List<Song> songs;
  final bool loading;
  final bool scanning;
  final LibraryPermission permission;
  final String? error;

  int get duplicates => songs.where((s) => s.duplicate).length;

  LibraryState copyWith({
    List<Song>? songs,
    bool? loading,
    bool? scanning,
    LibraryPermission? permission,
    String? error,
    bool clearError = false,
  }) =>
      LibraryState(
        songs: songs ?? this.songs,
        loading: loading ?? this.loading,
        scanning: scanning ?? this.scanning,
        permission: permission ?? this.permission,
        error: clearError ? null : (error ?? this.error),
      );
}

class LibraryNotifier extends Notifier<LibraryState> {
  @override
  LibraryState build() {
    Future.microtask(_init);
    return const LibraryState();
  }

  Future<Permission> _audioPermission() async =>
      (await ref.read(mediaStoreProvider).sdkInt()) >= 33 ? Permission.audio : Permission.storage;

  LibraryPermission _map(PermissionStatus s) {
    if (s.isGranted || s.isLimited) return LibraryPermission.granted;
    if (s.isPermanentlyDenied) return LibraryPermission.permanentlyDenied;
    return LibraryPermission.denied;
  }

  Future<void> _init() async {
    // Library comes from the local database: no MediaStore scan on every launch.
    try {
      final cached = await ref.read(databaseProvider).allSongs();
      final perm = _map(await (await _audioPermission()).status);
      state = LibraryState(songs: cached, loading: false, permission: perm);
      if (perm == LibraryPermission.granted && cached.isEmpty) await rescan();
    } catch (e) {
      // A broken database or a failed platform-channel call must not leave the
      // splash gate waiting for `loading: false` forever. Surface the failure
      // in the library UI instead and let the user retry from there.
      state = LibraryState(
        loading: false,
        error: 'Could not load your library: {error}'
            .tr
            .replaceAll('{error}', '$e'),
      );
    }
  }

  Future<void> requestAccess() async {
    final status = await (await _audioPermission()).request();
    await Permission.notification.request(); // needed on Android 13+ for the playback notification
    final perm = _map(status);
    state = state.copyWith(permission: perm);
    if (perm == LibraryPermission.granted) await rescan();
  }

  Future<void> rescan() async {
    if (state.scanning) return;
    state = state.copyWith(scanning: true, clearError: true);
    try {
      final scanned = await ref.read(mediaStoreProvider).querySongs();
      final songs = markDuplicates(scanned);
      await ref.read(databaseProvider).replaceSongs(songs);
      await ref.read(artworkCacheProvider).clearMisses();
      state = state.copyWith(songs: songs, scanning: false);
    } catch (e) {
      state = state.copyWith(scanning: false, error: 'Scan failed: {error}'.tr.replaceAll('{error}', '$e'));
    }
  }

  /// The oldest copy of a song (same title, artist and duration) is kept, later copies are flagged.
  @visibleForTesting
  static List<Song> markDuplicates(List<Song> songs) {
    final sorted = [...songs]..sort((a, b) => a.dateAdded.compareTo(b.dateAdded));
    final seen = <String>{};
    return [for (final s in sorted) seen.add(s.duplicateKey) ? s : s.copyWith(duplicate: true)];
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(LibraryNotifier.new);
