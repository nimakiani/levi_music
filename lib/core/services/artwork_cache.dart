import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'package:levi/core/services/media_store_service.dart';

/// Memory (LRU) + disk cache for cover art. Songs without art are remembered with a
/// ".none" marker so MediaStore is not queried again until the next rescan.
class ArtworkCache {
  ArtworkCache(this._ms);
  final MediaStoreService _ms;

  static const _maxMemory = 150;
  final _mem = <int, Uint8List?>{};
  final _inflight = <int, Future<Uint8List?>>{};
  Directory? _dir;

  Future<Directory> _cacheDir() async =>
      _dir ??= await Directory('${(await getApplicationCacheDirectory()).path}/artwork')
          .create(recursive: true);

  Future<Uint8List?> bytes(int id) {
    if (_mem.containsKey(id)) {
      final v = _mem.remove(id);
      _mem[id] = v;
      return Future.value(v);
    }
    return _inflight[id] ??= _load(id).whenComplete(() => _inflight.remove(id));
  }

  Future<Uint8List?> _load(int id) async {
    final dir = await _cacheDir();
    final jpg = File('${dir.path}/$id.jpg');
    final none = File('${dir.path}/$id.none');
    Uint8List? data;
    if (await jpg.exists()) {
      data = await jpg.readAsBytes();
    } else if (!await none.exists()) {
      try {
        data = await _ms.artwork(id, 500);
      } catch (_) {
        data = null;
      }
      if (data != null && data.isNotEmpty) {
        await jpg.writeAsBytes(data, flush: true);
      } else {
        data = null;
        await none.writeAsString('');
      }
    }
    _mem[id] = data;
    if (_mem.length > _maxMemory) _mem.remove(_mem.keys.first);
    return data;
  }

  /// File URI used for the system notification / lock screen artwork.
  Future<Uri?> fileUri(int id) async {
    await bytes(id);
    final dir = await _cacheDir();
    final f = File('${dir.path}/$id.jpg');
    return await f.exists() ? Uri.file(f.path) : null;
  }

  /// Forget "no artwork" markers (called on rescan so newly tagged files are retried).
  Future<void> clearMisses() async {
    final dir = await _cacheDir();
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.none')) await e.delete();
    }
    _mem.removeWhere((_, v) => v == null);
  }
}
