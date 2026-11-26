import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/constants/layout.dart';
import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/library/song_list.dart';
import 'package:levi/features/settings/settings_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = Theme.of(context).colorScheme.primary;
    final recentlyPlayed = ref.watch(recentlyPlayedProvider);
    final recentlyAdded = ref.watch(recentlyAddedProvider);
    final madeForYou = ref.watch(madeForYouProvider);
    final favorites = ref.watch(favoriteSongsProvider);
    final mostPlayed = ref.watch(mostPlayedProvider);
    final all = ref.watch(visibleSongsProvider);

    void openList(String title, List<Song> Function(WidgetRef) f, {String? empty}) =>
        pushPage(context, SongListPage(title: title, songsOf: f, emptyTitle: empty ?? 'Nothing here yet'.tr));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.only(bottom: kShellInset + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(colors: [accent, AuroraColors.accent2], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: const Icon(Icons.graphic_eq_rounded, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ShaderMask(
                    shaderCallback: (r) => LinearGradient(colors: [Colors.white, accent]).createShader(r),
                    child: const Text('LEVI', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 5, color: Colors.white)),
                  ),
                  Text('Welcome back'.tr, style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 13)),
                ]),
              ),
              IconButton(tooltip: 'History'.tr, icon: const Icon(Icons.history_rounded), onPressed: () => openList('Recently Played'.tr, (r) => r.watch(recentlyPlayedProvider), empty: 'Nothing played yet'.tr)),
              IconButton(tooltip: 'Search'.tr, icon: const Icon(Icons.search_rounded), onPressed: () => ref.read(shellTabProvider.notifier).state = 2),
              IconButton(tooltip: 'Settings'.tr, icon: const Icon(Icons.settings_rounded), onPressed: () => pushPage(context, const SettingsPage())),
            ]),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.3,
              children: [
                _QuickCard(icon: Icons.history_rounded, label: 'Recently Played'.tr, count: recentlyPlayed.length, onTap: () => openList('Recently Played'.tr, (r) => r.watch(recentlyPlayedProvider), empty: 'Nothing played yet'.tr)),
                _QuickCard(icon: Icons.favorite_rounded, label: 'Favorites'.tr, count: favorites.length, onTap: () => openList('Favorites'.tr, (r) => r.watch(favoriteSongsProvider), empty: 'No favorites yet'.tr)),
                _QuickCard(icon: Icons.local_fire_department_rounded, label: 'Most Played'.tr, count: mostPlayed.length, onTap: () => openList('Most Played'.tr, (r) => r.watch(mostPlayedProvider), empty: 'No play history yet'.tr)),
                _QuickCard(icon: Icons.library_music_rounded, label: 'All Songs'.tr, count: all.length, onTap: () => ref.read(shellTabProvider.notifier).state = 1),
              ],
            ),
          ),
          if (all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: FilledButton.icon(
                onPressed: () => ref.read(audioHandlerProvider).playSongs(all, 0, shuffle: true),
                icon: const Icon(Icons.shuffle_rounded),
                label: Text('Shuffle all songs'.tr),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ),
          _Shelf(title: 'Recently Played'.tr, songs: recentlyPlayed),
          _Shelf(title: 'Recently Added'.tr, songs: recentlyAdded.take(20).toList()),
          _Shelf(title: 'Made For You', subtitle: 'Based on what you listen to'.tr, songs: madeForYou),
          if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text('Your library is empty. Pull down on Library to rescan.'.tr, textAlign: TextAlign.center, style: const TextStyle(color: AuroraColors.textSecondary)),
            ),
        ],
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({required this.icon, required this.label, required this.count, required this.onTap});
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressableScale(
        scale: 0.96,
        onTap: onTap,
        child: GlassContainer(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text('$count', style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 12.5)),
              ]),
            ),
          ]),
        ),
      );
}

class _Shelf extends ConsumerWidget {
  const _Shelf({required this.title, required this.songs, this.subtitle});
  final String title;
  final String? subtitle;
  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 13)),
        ]),
      ),
      SizedBox(
        height: 196,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: songs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final s = songs[i];
            return PressableScale(
              scale: 0.95,
              onTap: () => playFromList(ref, songs, i),
              child: SizedBox(
                width: 140,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Artwork(songId: s.id, size: 140, radius: 18),
                  const SizedBox(height: 8),
                  Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(s.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 12.5)),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
