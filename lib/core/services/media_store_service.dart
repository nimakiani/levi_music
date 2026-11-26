import 'package:flutter/services.dart';

import 'package:levi/data/models/song.dart';

/// Thin wrapper over the native "aurora/media_store" channel (see MainActivity.kt).
class MediaStoreService {
  static const _ch = MethodChannel('aurora/media_store');

  Future<int> sdkInt() async => (await _ch.invokeMethod<int>('sdkInt')) ?? 0;

  Future<List<Song>> querySongs() async {
    final raw = await _ch.invokeMethod<List<dynamic>>('querySongs') ?? const [];
    final out = <Song>[];
    for (final e in raw) {
      final song = Song.fromScan(Map<String, dynamic>.from(e as Map));
      if (song != null) out.add(song);
    }
    return out;
  }

  Future<Uint8List?> artwork(int songId, int px) =>
      _ch.invokeMethod<Uint8List>('artwork', {'id': songId, 'size': px});

  Future<bool> openOutputSwitcher() async =>
      (await _ch.invokeMethod<bool>('openOutputSwitcher')) ?? false;
}
