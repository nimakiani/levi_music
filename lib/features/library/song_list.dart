import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/constants/layout.dart';
import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/core/widgets/glass_scaffold.dart';
import 'package:levi/core/widgets/song_tile.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/settings/settings_provider.dart';

/// Plays [songs] starting at [index]; honours the "tap plays whole list / only the song" setting.
void playFromList(WidgetRef ref, List<Song> songs, int index) {
  final handler = ref.read(audioHandlerProvider);
  if (ref.read(settingsProvider).playAllOnTap) {
    handler.playSongs(songs, index);
  } else {
    handler.playSongs([songs[index]], 0);
  }
}

/// Header with Play / Shuffle buttons + a lazily built, fixed-extent list.
class SongList extends ConsumerWidget {
  const SongList({super.key, required this.songs, this.emptyTitle = 'Nothing here yet', this.emptyMessage, this.onRefresh, this.bottomInset = kShellInset});
  final List<Song> songs;
  final String emptyTitle;
  final String? emptyMessage;
  final Future<void> Function()? onRefresh;
  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) {
      return EmptyState(icon: Icons.music_off_rounded, title: emptyTitle, message: emptyMessage);
    }
    final handler = ref.read(audioHandlerProvider);
    final list = ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemExtent: SongTile.height,
      padding: EdgeInsets.only(bottom: bottomInset + MediaQuery.paddingOf(context).bottom),
      itemCount: songs.length,
      itemBuilder: (context, i) => SongTile(song: songs[i], onTap: () => playFromList(ref, songs, i)),
    );
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(children: [
          Text('{count} songs'.tr.replaceAll('{count}', '${songs.length}'), style: const TextStyle(color: AuroraColors.textSecondary)),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: () => handler.playSongs(songs, 0, shuffle: true),
            icon: const Icon(Icons.shuffle_rounded, size: 18),
            label: Text('Shuffle'.tr),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => handler.playSongs(songs, 0),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text('Play'.tr),
          ),
        ]),
      ),
      Expanded(child: onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list)),
    ]);
  }
}

/// Generic page that shows a (live) list of songs: favourites, an album, an artist, ...
class SongListPage extends ConsumerWidget {
  const SongListPage({super.key, required this.title, required this.songsOf, this.emptyTitle = 'Nothing here yet', this.emptyMessage});
  final String title;
  final List<Song> Function(WidgetRef ref) songsOf;
  final String emptyTitle;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassScaffold(
        title: title,
        body: SongList(songs: songsOf(ref), emptyTitle: emptyTitle, emptyMessage: emptyMessage, bottomInset: kMiniPlayerInset),
      );
}
