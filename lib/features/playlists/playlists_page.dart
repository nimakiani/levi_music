import 'package:levi/core/l10n/app_strings.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/constants/layout.dart';
import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/glass_scaffold.dart';
import 'package:levi/core/widgets/sheets.dart';
import 'package:levi/core/widgets/song_tile.dart';
import 'package:levi/data/models/playlist.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/library/song_list.dart';
import 'package:levi/features/library/user_data.dart';

/// Cover: custom image if set, otherwise the first song's artwork.
class PlaylistCover extends StatelessWidget {
  const PlaylistCover({super.key, required this.info, required this.size, this.radius = 16});
  final PlaylistInfo info;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final path = info.coverPath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.file(File(path), width: size, height: size, fit: BoxFit.cover, cacheWidth: (size * 3).round()),
      );
    }
    return Artwork(songId: info.coverSongId, size: size, radius: radius);
  }
}

class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
          child: Row(children: [
            Text('Playlists'.tr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const Spacer(),
            GlassIconButton(
              icon: Icons.add_rounded,
              tooltip: 'New playlist'.tr,
              onTap: () async {
                final name = await promptText(context, title: 'New playlist'.tr, hint: 'Playlist name'.tr, action: 'Create'.tr);
                if (name != null) await ref.read(playlistsProvider.notifier).create(name);
              },
            ),
          ]),
        ),
        Expanded(
          child: playlists.isEmpty
              ? EmptyState(icon: Icons.queue_music_rounded, title: 'No playlists yet'.tr, message: 'Tap + to create your first playlist.'.tr)
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, kShellInset + MediaQuery.paddingOf(context).bottom),
                  itemCount: playlists.length,
                  itemBuilder: (context, i) {
                    final p = playlists[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: PressableScale(
                        scale: 0.97,
                        onTap: () => pushPage(context, PlaylistDetailPage(playlistId: p.id)),
                        child: GlassContainer(
                          radius: 22,
                          padding: const EdgeInsets.all(12),
                          child: Row(children: [
                            PlaylistCover(info: p, size: 64),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text('${plural(p.count, 'song'.tr, 'songs'.tr)} · ${formatTotal(p.duration)}', style: const TextStyle(color: AuroraColors.textSecondary)),
                              ]),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AuroraColors.textSecondary),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

enum _Sort { title, artist, duration, recent }

class PlaylistDetailPage extends ConsumerWidget {
  const PlaylistDetailPage({super.key, required this.playlistId});
  final int playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(playlistsProvider).where((p) => p.id == playlistId).firstOrNull;
    final idsAsync = ref.watch(playlistTrackIdsProvider(playlistId));
    final byId = ref.watch(songsByIdProvider);
    final notifier = ref.read(playlistsProvider.notifier);
    if (info == null) return GlassScaffold(title: 'Playlist'.tr, body: const SizedBox.shrink());

    final ids = idsAsync.valueOrNull ?? const <int>[];
    final songs = <Song>[for (final id in ids) if (byId[id] != null) byId[id]!];
    final missing = [for (final id in ids) if (byId[id] == null) id]; // kept so nothing is lost silently

    Future<void> save(List<Song> ordered) => notifier.setOrder(playlistId, [...ordered.map((s) => s.id), ...missing]);

    void sortBy(_Sort s) {
      final l = [...songs];
      switch (s) {
        case _Sort.title:
          l.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        case _Sort.artist:
          l.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        case _Sort.duration:
          l.sort((a, b) => a.durationMs.compareTo(b.durationMs));
        case _Sort.recent:
          l.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
      }
      save(l);
    }

    return GlassScaffold(
      title: info.name,
      actions: [
        PopupMenuButton<String>(
          color: AuroraColors.surface,
          onSelected: (v) async {
            switch (v) {
              case 'rename':
                final name = await promptText(context, title: 'Rename playlist'.tr, initial: info.name);
                if (name != null) await notifier.rename(info.id, name);
              case 'cover':
                await notifier.pickCover(info);
              case 'delete':
                final ok = await confirmDialog(context, title: 'Delete playlist?'.tr, message: '"{name}" will be deleted. Your music files are not affected.'.tr.replaceAll('{name}', info.name), action: 'Delete'.tr);
                if (ok) {
                  await notifier.delete(info);
                  if (context.mounted) Navigator.pop(context);
                }
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'rename', child: Text('Rename'.tr)),
            PopupMenuItem(value: 'cover', child: Text('Change cover image'.tr)),
            PopupMenuItem(value: 'delete', child: Text('Delete playlist'.tr)),
          ],
        ),
      ],
      body: songs.isEmpty
          ? EmptyState(
              icon: Icons.playlist_add_rounded,
              title: 'This playlist is empty'.tr,
              action: FilledButton.icon(
                onPressed: () => pushPage(context, SongPickerPage(playlistId: playlistId)),
                icon: const Icon(Icons.add_rounded),
                label: Text('Add songs'.tr),
              ),
            )
          : ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: EdgeInsets.only(bottom: kMiniPlayerInset + MediaQuery.paddingOf(context).bottom),
              header: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(children: [
                  PlaylistCover(info: info, size: 84, radius: 18),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${plural(info.count, 'song'.tr, 'songs'.tr)} · ${formatTotal(info.duration)}', style: const TextStyle(color: AuroraColors.textSecondary)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        FilledButton.icon(
                            onPressed: () => ref.read(audioHandlerProvider).playSongs(songs, 0),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text('Play'.tr)),
                        OutlinedButton(
                            onPressed: () => ref.read(audioHandlerProvider).playSongs(songs, 0, shuffle: true),
                            child: const Icon(Icons.shuffle_rounded, size: 18)),
                        OutlinedButton(onPressed: () => pushPage(context, SongPickerPage(playlistId: playlistId)), child: const Icon(Icons.add_rounded, size: 18)),
                        PopupMenuButton<_Sort>(
                          color: AuroraColors.surface,
                          tooltip: 'Sort'.tr,
                          icon: const Icon(Icons.sort_rounded),
                          onSelected: sortBy,
                          itemBuilder: (_) => [
            PopupMenuItem(value: _Sort.title, child: Text('Sort by title'.tr)),
            PopupMenuItem(value: _Sort.artist, child: Text('Sort by artist'.tr)),
            PopupMenuItem(value: _Sort.duration, child: Text('Sort by duration'.tr)),
            PopupMenuItem(value: _Sort.recent, child: Text('Sort by date added'.tr)),
                          ],
                        ),
                      ]),
                    ]),
                  ),
                ]),
              ),
              itemCount: songs.length,
              onReorderItem: (o, n) {
                final l = [...songs];
                l.insert(n, l.removeAt(o));
                save(l);
              },
              itemBuilder: (context, i) {
                final s = songs[i];
                return SongTile(
                  key: ValueKey('pl-${s.id}'),
                  song: s,
                  onTap: () => playFromList(ref, songs, i),
                  onRemoveFromPlaylist: () => save([...songs]..removeAt(i)),
                  trailing: ReorderableDragStartListener(
                    index: i,
                    child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_handle_rounded, color: AuroraColors.textSecondary)),
                  ),
                );
              },
            ),
    );
  }
}

/// Multi-select picker used to add songs to a playlist.
class SongPickerPage extends ConsumerStatefulWidget {
  const SongPickerPage({super.key, required this.playlistId});
  final int playlistId;

  @override
  ConsumerState<SongPickerPage> createState() => _SongPickerPageState();
}

class _SongPickerPageState extends ConsumerState<SongPickerPage> {
  final _selected = <int>{};
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final existing = (ref.watch(playlistTrackIdsProvider(widget.playlistId)).valueOrNull ?? const <int>[]).toSet();
    final all = ref.watch(visibleSongsProvider);
    final q = _q.toLowerCase();
    final songs = q.isEmpty ? all : all.where((s) => s.title.toLowerCase().contains(q) || s.artist.toLowerCase().contains(q)).toList();
    return GlassScaffold(
      title: _selected.isEmpty ? 'Add songs'.tr : '{count} selected'.tr.replaceAll('{count}', '${_selected.length}'),
      showMiniPlayer: false,
      actions: [
        TextButton(
          onPressed: _selected.isEmpty
              ? null
              : () async {
                  final n = await ref.read(playlistsProvider.notifier).addSongs(widget.playlistId, _selected.toList());
                  toast('Added {songs}'.tr.replaceAll('{songs}', plural(n, 'song'.tr, 'songs'.tr)));
                  if (context.mounted) Navigator.pop(context);
                },
          child: Text('Add'.tr),
        ),
      ],
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'Filter songs'.tr,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemExtent: SongTile.height,
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final s = songs[i];
              final inList = existing.contains(s.id);
              return CheckboxListTile(
                value: inList || _selected.contains(s.id),
                enabled: !inList,
                secondary: Artwork(songId: s.id, size: 46, radius: 10),
                title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(inList ? 'Already in playlist'.tr : s.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary)),
                onChanged: (v) => setState(() => v == true ? _selected.add(s.id) : _selected.remove(s.id)),
              );
            },
          ),
        ),
      ]),
    );
  }
}
