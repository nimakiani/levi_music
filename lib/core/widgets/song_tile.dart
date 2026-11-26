import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/song_actions.dart';
import 'package:levi/data/models/song.dart';
import 'package:levi/features/library/user_data.dart';

class SongTile extends ConsumerWidget {
  const SongTile({super.key, required this.song, required this.onTap, this.trailing, this.onRemoveFromPlaylist});
  final Song song;
  final VoidCallback onTap;
  final Widget? trailing;
  final VoidCallback? onRemoveFromPlaylist;

  static const double height = 68;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCurrent = ref.watch(currentSongIdProvider.select((id) => id == song.id));
    final isFav = ref.watch(favoritesProvider.select((m) => m.containsKey(song.id)));
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      onLongPress: () => showSongMenu(context, ref, song, onRemoveFromPlaylist: onRemoveFromPlaylist),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(children: [
            Artwork(songId: song.id, size: 48, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: isCurrent ? accent : Colors.white)),
                const SizedBox(height: 2),
                Text('${song.artist} · ${formatDuration(song.duration)}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AuroraColors.textSecondary)),
              ]),
            ),
            if (isFav) Icon(Icons.favorite_rounded, size: 16, color: accent),
            if (isCurrent) Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.graphic_eq_rounded, size: 20, color: accent)),
            trailing ??
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, color: AuroraColors.textSecondary),
                  onPressed: () => showSongMenu(context, ref, song, onRemoveFromPlaylist: onRemoveFromPlaylist),
                ),
          ]),
        ),
      ),
    );
  }
}
