import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/sheets.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/user_data.dart';

/// Context menu for a song. Every entry performs a real action.
Future<void> showSongMenu(BuildContext context, WidgetRef ref, Song song,
    {VoidCallback? onRemoveFromPlaylist}) {
  final handler = ref.read(audioHandlerProvider);
  final isFav = ref.read(favoritesProvider).containsKey(song.id);
  return showGlassSheet(context, (ctx) {
    void run(VoidCallback f) {
      Navigator.pop(ctx);
      f();
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Row(children: [
          Artwork(songId: song.id, size: 52, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary)),
            ]),
          ),
        ]),
      ),
      const Divider(height: 1),
      SheetAction(icon: Icons.playlist_play_rounded, label: 'Play next'.tr, onTap: () => run(() {
            handler.playNext(song);
            toast('Will play next'.tr);
          })),
      SheetAction(icon: Icons.queue_music_rounded, label: 'Add to queue'.tr, onTap: () => run(() {
            handler.addToQueue(song);
            toast('Added to queue'.tr);
          })),
      SheetAction(icon: Icons.playlist_add_rounded, label: 'Add to playlist'.tr, onTap: () => run(() => showPlaylistPicker(context, ref, [song.id]))),
      SheetAction(
        icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        label: isFav ? 'Remove from favorites'.tr : 'Add to favorites'.tr,
        onTap: () => run(() => ref.read(favoritesProvider.notifier).toggle(song.id)),
      ),
      if (onRemoveFromPlaylist != null)
        SheetAction(icon: Icons.remove_circle_outline_rounded, label: 'Remove from this playlist'.tr, onTap: () => run(onRemoveFromPlaylist)),
      SheetAction(icon: Icons.info_outline_rounded, label: 'Song info'.tr, onTap: () => run(() => showSongInfo(context, song))),
      const SizedBox(height: 8),
    ]);
  });
}

Future<void> showPlaylistPicker(BuildContext context, WidgetRef ref, List<int> songIds) {
  return showGlassSheet(context, (ctx) {
    final playlists = ref.read(playlistsProvider);
    Future<void> add(int id, String name) async {
      Navigator.pop(ctx);
      final n = await ref.read(playlistsProvider.notifier).addSongs(id, songIds);
      toast(n == 0 ? 'Already in "{name}"'.tr.replaceAll('{name}', name) : 'Added to "{name}"'.tr.replaceAll('{name}', name));
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      SheetTitle('Add to playlist'.tr),
      SheetAction(
        icon: Icons.add_rounded,
        label: 'New playlist'.tr,
        color: Theme.of(ctx).colorScheme.primary,
        onTap: () async {
          Navigator.pop(ctx);
          final name = await promptText(context, title: 'New playlist'.tr, hint: 'Playlist name'.tr, action: 'Create'.tr);
          if (name == null) return;
          await ref.read(playlistsProvider.notifier).create(name, songIds: songIds);
          toast('Added to "{name}"'.tr.replaceAll('{name}', name));
        },
      ),
      for (final p in playlists)
        SheetAction(icon: Icons.queue_music_rounded, label: p.name, subtitle: plural(p.count, 'song'.tr, 'songs'.tr), onTap: () => add(p.id, p.name)),
      const SizedBox(height: 8),
    ]);
  });
}

Future<void> showSongInfo(BuildContext context, Song s) {
  Widget row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 92, child: Text(k, style: const TextStyle(color: AuroraColors.textSecondary))),
          Expanded(child: Text(v)),
        ]),
      );
  return showGlassDialog(
    context,
    Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Song info'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      row('Title'.tr, s.title),
      row('Artist'.tr, s.artist),
      row('Album'.tr, s.album),
      row('Genre'.tr, s.genre),
      row('Format'.tr, s.format),
      row('Bitrate'.tr, s.bitrateKbps > 0 ? '~{value} kbps (average)'.tr.replaceAll('{value}', '${s.bitrateKbps}') : '-'),
      row('Duration'.tr, formatDuration(s.duration)),
      row('Size'.tr, formatBytes(s.size)),
      row('Path'.tr, s.path.isEmpty ? s.uri : s.path),
      const SizedBox(height: 8),
      Align(alignment: Alignment.centerRight, child: Builder(builder: (ctx) => TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Close'.tr)))),
    ]),
  );
}
