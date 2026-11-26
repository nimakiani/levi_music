import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/features/player/now_playing_page.dart';

/// Floating liquid-glass mini player. It only reads state from the audio handler, so it can be
/// rebuilt freely without affecting playback.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(mediaItemProvider).valueOrNull;
    final handler = ref.read(audioHandlerProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: item == null
          ? const SizedBox(width: double.infinity)
          : GestureDetector(
              onTap: () => pushNowPlaying(context),
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -200) handler.skipToNext();
                if (v > 200) handler.skipToPrevious();
              },
              child: GlassContainer(
                radius: 22,
                child: SizedBox(
                  height: 66,
                  child: Stack(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
                      child: Row(children: [
                        Artwork(songId: item.extras?['songId'] as int?, size: 46, radius: 12, heroTag: 'now-artwork'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                            Text(item.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AuroraColors.textSecondary, fontSize: 12.5)),
                          ]),
                        ),
                        const _PlayPauseButton(size: 26),
                        IconButton(icon: const Icon(Icons.skip_next_rounded, size: 28), onPressed: handler.skipToNext),
                      ]),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 0,
                      child: _MiniProgress(duration: item.duration, color: accent),
                    ),
                  ]),
                ),
              ),
            ),
    );
  }
}

class _PlayPauseButton extends ConsumerWidget {
  const _PlayPauseButton({required this.size});
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(isPlayingProvider);
    final handler = ref.read(audioHandlerProvider);
    return IconButton(
      onPressed: playing ? handler.pause : handler.play,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
        child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, key: ValueKey(playing), size: size + 6),
      ),
    );
  }
}

class _MiniProgress extends ConsumerWidget {
  const _MiniProgress({required this.duration, required this.color});
  final Duration? duration;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = duration?.inMilliseconds ?? 0;
    return StreamBuilder<Duration>(
      stream: ref.read(audioHandlerProvider).positionStream,
      builder: (context, snap) {
        final pos = snap.data?.inMilliseconds ?? 0;
        final v = total <= 0 ? 0.0 : (pos / total).clamp(0.0, 1.0).toDouble();
        return ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(value: v, minHeight: 2.5, color: color, backgroundColor: Colors.white12),
        );
      },
    );
  }
}

/// Opens the full Now Playing screen with a slide-up transition (shared Hero artwork).
Future<void> pushNowPlaying(BuildContext context) => Navigator.of(context).push(PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => const NowPlayingPage(),
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 340),
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return SlideTransition(
          position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    ));

/// Shared play/pause button reused by Now Playing.
class PlayPauseIcon extends StatelessWidget {
  const PlayPauseIcon({super.key, required this.playing, required this.size, this.color = Colors.white});
  final bool playing;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
        child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, key: ValueKey(playing), size: size, color: color),
      );
}
