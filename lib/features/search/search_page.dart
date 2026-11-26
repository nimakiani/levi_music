import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/constants/layout.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/core/widgets/song_tile.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/library_page.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/library/song_list.dart';
import 'package:levi/features/library/user_data.dart';
import 'package:levi/features/playlists/playlists_page.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _c = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool _hit(String text) => text.toLowerCase().contains(_q);

  @override
  Widget build(BuildContext context) {
    final songs = ref.watch(visibleSongsProvider);
    final albums = ref.watch(albumsProvider);
    final artists = ref.watch(artistsProvider);
    final playlists = ref.watch(playlistsProvider);
    final bottom = kShellInset + MediaQuery.paddingOf(context).bottom;

    final List<Song> mSongs = _q.isEmpty ? <Song>[] : songs.where((s) => _hit(s.title) || _hit(s.artist) || _hit(s.album)).toList();
    final mAlbums = _q.isEmpty ? const [] : albums.where((g) => _hit(g.title)).toList();
    final mArtists = _q.isEmpty ? const [] : artists.where((g) => _hit(g.title)).toList();
    final mPlaylists = _q.isEmpty ? const [] : playlists.where((p) => _hit(p.name)).toList();
    final none = _q.isNotEmpty && mSongs.isEmpty && mAlbums.isEmpty && mArtists.isEmpty && mPlaylists.isEmpty;

    Widget header(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AuroraColors.textSecondary)));

    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _c,
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Songs, artists, albums, playlists'.tr,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _q.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () { _c.clear(); setState(() => _q = ''); }),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.07),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: _q.isEmpty
              ? EmptyState(icon: Icons.search_rounded, title: 'Search your library'.tr, message: 'Results update as you type.'.tr)
              : none
                  ? EmptyState(icon: Icons.search_off_rounded, title: 'No results for "{query}"'.tr.replaceAll('{query}', _c.text))
                  : ListView(padding: EdgeInsets.only(bottom: bottom), children: [
                      if (mSongs.isNotEmpty) header('Songs'.tr),
                      for (var i = 0; i < mSongs.length && i < 40; i++)
                        SongTile(song: mSongs[i], onTap: () => playFromList(ref, mSongs, i)),
                      if (mArtists.isNotEmpty) header('Artists'.tr),
                      for (final g in mArtists.take(10))
                        ListTile(leading: const Icon(Icons.person_rounded), title: Text(g.title), subtitle: Text(plural(g.songs.length, 'song'.tr, 'songs'.tr)), onTap: () => openGroup(context, g)),
                      if (mAlbums.isNotEmpty) header('Albums'.tr),
                      for (final g in mAlbums.take(10))
                        ListTile(leading: const Icon(Icons.album_rounded), title: Text(g.title), subtitle: Text(g.subtitle), onTap: () => openGroup(context, g)),
                      if (mPlaylists.isNotEmpty) header('Playlists'.tr),
                      for (final p in mPlaylists)
                        ListTile(leading: const Icon(Icons.queue_music_rounded), title: Text(p.name), subtitle: Text(plural(p.count, 'song'.tr, 'songs'.tr)), onTap: () => pushPage(context, PlaylistDetailPage(playlistId: p.id))),
                    ]),
        ),
      ]),
    );
  }
}
