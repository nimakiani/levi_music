import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/constants/layout.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/library/song_list.dart';

class LibraryPage extends ConsumerWidget {
  const LibraryPage({super.key});

  static List<String> get _tabs => [
        'All Songs'.tr, 'Recently Added'.tr, 'Recently Played'.tr, 'Most Played'.tr,
        'Albums'.tr, 'Artists'.tr, 'Genres'.tr, 'Folders'.tr,
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanning = ref.watch(libraryProvider.select((s) => s.scanning));
    final accent = Theme.of(context).colorScheme.primary;
    return DefaultTabController(
      length: _tabs.length,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
            child: Row(children: [
              Text('Library'.tr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const Spacer(),
              scanning
                  ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)))
                  : IconButton(tooltip: 'Rescan library'.tr, icon: const Icon(Icons.refresh_rounded), onPressed: () => ref.read(libraryProvider.notifier).rescan()),
            ]),
          ),
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.label,
            indicatorColor: accent,
            labelColor: Colors.white,
            unselectedLabelColor: AuroraColors.textSecondary,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [for (final t in _tabs) Tab(text: t)],
          ),
          Expanded(
            child: TabBarView(children: [
              _AllSongs(),
              Consumer(builder: (c, r, _) => SongList(songs: r.watch(recentlyAddedProvider), emptyTitle: 'No songs yet'.tr)),
              Consumer(builder: (c, r, _) => SongList(songs: r.watch(recentlyPlayedProvider), emptyTitle: 'Nothing played yet'.tr, emptyMessage: 'Songs you play show up here.'.tr)),
              Consumer(builder: (c, r, _) => SongList(songs: r.watch(mostPlayedProvider), emptyTitle: 'No play history yet'.tr, emptyMessage: 'Your most played songs are counted from real listening.'.tr)),
               _GroupGrid(provider: albumsProvider, round: false),
               _GroupList(provider: artistsProvider, icon: Icons.person_rounded, round: true),
               _GroupList(provider: genresProvider, icon: Icons.category_rounded),
               _GroupList(provider: foldersProvider, icon: Icons.folder_rounded),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _AllSongs extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    final songs = ref.watch(visibleSongsProvider);
    if (lib.loading || (lib.scanning && songs.isEmpty)) return const Center(child: CircularProgressIndicator());
    return SongList(
      songs: songs,
      emptyTitle: lib.error ?? 'No music found'.tr,
      emptyMessage: lib.error == null ? 'Add audio files to your phone, then pull down to rescan.'.tr : null,
      onRefresh: () => ref.read(libraryProvider.notifier).rescan(),
    );
  }
}

class _GroupGrid extends ConsumerWidget {
  const _GroupGrid({required this.provider, required this.round});
  final ProviderListenable<List<SongGroup>> provider;
  final bool round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(provider);
    if (groups.isEmpty) return EmptyState(icon: Icons.album_rounded, title: 'Nothing here yet'.tr.tr);
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(16, 12, 16, kShellInset + MediaQuery.paddingOf(context).bottom),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: 0.82),
      itemCount: groups.length,
      itemBuilder: (context, i) {
        final g = groups[i];
        return GestureDetector(
          onTap: () => openGroup(context, g),
          child: LayoutBuilder(builder: (context, c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Artwork(songId: g.coverSongId, size: c.maxWidth, radius: 18),
            const SizedBox(height: 8),
            Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(g.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 13)),
          ])),
        );
      },
    );
  }
}

class _GroupList extends ConsumerWidget {
  const _GroupList({required this.provider, required this.icon, this.round = false});
  final ProviderListenable<List<SongGroup>> provider;
  final IconData icon;
  final bool round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(provider);
    if (groups.isEmpty) return EmptyState(icon: icon, title: 'Nothing here yet'.tr);
    return ListView.builder(
      padding: EdgeInsets.only(bottom: kShellInset + MediaQuery.paddingOf(context).bottom),
      itemExtent: 68,
      itemCount: groups.length,
      itemBuilder: (context, i) {
        final g = groups[i];
        return ListTile(
          onTap: () => openGroup(context, g),
          leading: round
              ? ClipOval(child: Artwork(songId: g.coverSongId, size: 48, radius: 0))
              : Artwork(songId: g.coverSongId, size: 48, radius: 12),
          title: Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(g.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary)),
          trailing: Text('${g.songs.length}', style: const TextStyle(color: AuroraColors.textSecondary)),
        );
      },
    );
  }
}

void openGroup(BuildContext context, SongGroup g) {
  final List<Song> songs = g.songs;
  pushPage(context, SongListPage(title: g.title, songsOf: (_) => songs));
}
