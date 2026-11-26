import 'package:flutter_test/flutter_test.dart';

import 'package:levi/core/services/equalizer_controller.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/lyrics/lrc.dart';

Song _song(int id, String title, int added) => Song(
    id: id, title: title, artist: 'A', album: 'B', albumId: 1, durationMs: 180000, path: '/m/$id.mp3',
    uri: 'content://x/$id', dateAdded: added, size: 1, track: 1, genre: 'g', folder: '/m');

void main() {
  test('parses synced LRC with offset and multiple tags', () {
    final l = parseLyrics('[ar:X]\n[offset:500]\n[00:01.00]one\n[00:02.50][00:05.00]two')!;
    expect(l.synced, isTrue);
    expect(l.lines.length, 3);
    expect(l.lines.first.time, const Duration(milliseconds: 500));
    expect(l.indexAt(const Duration(seconds: 3)), 1);
    expect(l.indexAt(Duration.zero), -1);
  });

  test('plain text becomes unsynced lyrics, empty becomes null', () {
    expect(parseLyrics('hello\nworld')!.synced, isFalse);
    expect(parseLyrics('   \n'), isNull);
  });

  test('duplicates: oldest copy is kept', () {
    final r = LibraryNotifier.markDuplicates([_song(2, 'Same', 20), _song(1, 'Same', 10), _song(3, 'Other', 30)]);
    expect(r.firstWhere((s) => s.id == 1).duplicate, isFalse);
    expect(r.firstWhere((s) => s.id == 2).duplicate, isTrue);
    expect(r.firstWhere((s) => s.id == 3).duplicate, isFalse);
  });

  test('preset curves are interpolated to the band count', () {
    expect(EqualizerController.curveFor('Rock', 5), [5, 3, -1, 3, 5]);
    expect(EqualizerController.curveFor('Flat', 3), [0, 0, 0]);
    expect(EqualizerController.curveFor('Rock', 9).length, 9);
  });
}
