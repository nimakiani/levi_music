import 'package:levi/core/l10n/app_strings.dart';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/lyrics/lrc.dart';

/// Lyrics source order: lyrics imported into the app, then a sidecar .lrc next to the audio
/// file (only readable where the OS allows it - see README), otherwise nothing is shown.
final lyricsProvider = FutureProvider.autoDispose.family<Lyrics?, int>((ref, songId) async {
  final db = ref.watch(databaseProvider);
  final stored = await db.getLyrics(songId);
  if (stored != null) return parseLyrics(stored);
  final song = ref.read(songsByIdProvider)[songId];
  if (song == null || song.path.isEmpty) return null;
  try {
    final f = File(p.setExtension(song.path, '.lrc'));
    if (await f.exists()) return parseLyrics(utf8.decode(await f.readAsBytes(), allowMalformed: true));
  } catch (_) {/* not readable under scoped storage */}
  return null;
});

Future<void> importLyrics(WidgetRef ref, int songId) async {
  final files = await FilePicker.pickFiles(
      type: FileType.custom, allowedExtensions: ['lrc', 'txt']);
  if (files.isEmpty) return;
  final bytes = await files.single.readAsBytes();
  final text = utf8.decode(bytes, allowMalformed: true);
  if (parseLyrics(text) == null) {
    toast('That file contains no lyrics'.tr);
    return;
  }
  await ref.read(databaseProvider).setLyrics(songId, text);
  ref.invalidate(lyricsProvider(songId));
}

class LyricsView extends ConsumerStatefulWidget {
  const LyricsView({super.key, required this.songId});
  final int songId;

  @override
  ConsumerState<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends ConsumerState<LyricsView> {
  static const double _extent = 72;
  final _controller = ScrollController();
  int _last = -2;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(lyricsProvider(widget.songId));
    final handler = ref.read(audioHandlerProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => EmptyState(icon: Icons.lyrics_outlined, title: 'Could not load lyrics'.tr),
      data: (lyrics) {
        if (lyrics == null) {
          return EmptyState(
            icon: Icons.lyrics_outlined,
            title: 'No lyrics found'.tr,
            message: 'No lyrics file was found for this song. You can import an .lrc (synced) or .txt file.'.tr,
            action: FilledButton.icon(
              onPressed: () => importLyrics(ref, widget.songId),
              icon: const Icon(Icons.file_open_rounded),
              label: Text('Import lyrics file'.tr),
            ),
          );
        }
        if (!lyrics.synced) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [for (final l in lyrics.lines) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(l.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.4)))],
          );
        }
        return LayoutBuilder(builder: (context, c) {
          final pad = c.maxHeight / 2 - _extent / 2;
          return StreamBuilder<Duration>(
            stream: handler.positionStream,
            builder: (context, snap) {
              final idx = lyrics.indexAt(snap.data ?? Duration.zero);
              if (idx != _last) {
                _last = idx;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!_controller.hasClients || idx < 0) return;
                  _controller.animateTo(
                    (idx * _extent).clamp(0.0, _controller.position.maxScrollExtent).toDouble(),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                  );
                });
              }
              return ListView.builder(
                controller: _controller,
                itemExtent: _extent,
                padding: EdgeInsets.symmetric(vertical: pad < 0 ? 0 : pad),
                itemCount: lyrics.lines.length,
                itemBuilder: (context, i) {
                  final active = i == idx;
                  final line = lyrics.lines[i];
                  return InkWell(
                    onTap: () => handler.seek(line.time),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: active ? 23 : 19,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                          color: active ? Colors.white : AuroraColors.textSecondary.withValues(alpha: 0.7),
                        ),
                        child: Text(line.text.isEmpty ? '♪' : line.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  );
                },
              );
            },
          );
        });
      },
    );
  }
}
