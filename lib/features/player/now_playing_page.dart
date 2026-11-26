import 'package:levi/core/l10n/app_strings.dart';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/services/audio_handler.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/mini_player.dart' show PlayPauseIcon;
import 'package:levi/core/widgets/song_actions.dart';
import 'package:levi/features/equalizer/equalizer_page.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/library/user_data.dart';
import 'package:levi/features/lyrics/lyrics_view.dart';
import 'package:levi/features/player/queue_sheet.dart';
import 'package:levi/features/player/seek_bar.dart';
import 'package:levi/features/player/sleep_speed_sheets.dart';
import 'package:levi/features/settings/settings_provider.dart';

class NowPlayingPage extends ConsumerStatefulWidget {
  const NowPlayingPage({super.key});

  @override
  ConsumerState<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<NowPlayingPage> {
  bool _lyrics = false;

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(mediaItemProvider).valueOrNull;
    if (item == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const Scaffold();
    }
    final songId = item.extras?['songId'] as int?;
    final dynamicColors = ref.watch(settingsProvider.select((s) => s.dynamicColors));
    final fromArt = (dynamicColors && songId != null) ? ref.watch(dominantColorProvider(songId)).valueOrNull : null;
    final tint = fromArt ?? Theme.of(context).colorScheme.primary;
    final playing = ref.watch(isPlayingProvider);

    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: _DynamicBackground(color: tint)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(children: [
              _TopBar(songId: songId),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _lyrics && songId != null
                      ? LyricsView(key: ValueKey('lyrics-$songId'), songId: songId)
                      : _ArtworkPane(key: const ValueKey('art'), songId: songId, playing: playing),
                ),
              ),
              const SizedBox(height: 14),
              _TrackInfo(item: item, songId: songId),
              SeekBar(duration: item.duration),
              const _Controls(),
              const SizedBox(height: 14),
              _ActionsBar(
                lyricsOn: _lyrics,
                onLyrics: () => setState(() => _lyrics = !_lyrics),
              ),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _DynamicBackground extends StatelessWidget {
  const _DynamicBackground({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: color),
        duration: const Duration(milliseconds: 700),
        builder: (context, c, _) {
          final base = c ?? color;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55, 1],
                colors: [
                  Color.lerp(AuroraColors.background, base, 0.75)!,
                  Color.lerp(AuroraColors.background, base, 0.25)!,
                  AuroraColors.background,
                ],
              ),
            ),
          );
        },
      );
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.songId});
  final int? songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
        height: 56,
        child: Row(children: [
          IconButton(icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 34), onPressed: () => Navigator.of(context).pop()),
          Expanded(
            child: Center(
              child: Text('NOW PLAYING'.tr, style: const TextStyle(fontSize: 12, letterSpacing: 2.4, fontWeight: FontWeight.w700, color: AuroraColors.textSecondary)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_horiz_rounded, size: 28),
            onPressed: () {
              final song = songId == null ? null : ref.read(songsByIdProvider)[songId];
              if (song != null) showSongMenu(context, ref, song);
            },
          ),
        ]),
      );
}

class _ArtworkPane extends ConsumerWidget {
  const _ArtworkPane({super.key, required this.songId, required this.playing});
  final int? songId;
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.read(audioHandlerProvider);
    return Center(
      child: LayoutBuilder(builder: (context, c) {
        final size = math.min(c.maxWidth, c.maxHeight);
        return GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -200) handler.skipToNext();
            if (v > 200) handler.skipToPrevious();
          },
          child: AnimatedScale(
            scale: playing ? 1.0 : 0.88,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 40, offset: const Offset(0, 24))],
              ),
              child: Artwork(songId: songId, size: size, radius: 32, heroTag: 'now-artwork'),
            ),
          ),
        );
      }),
    );
  }
}

class _TrackInfo extends ConsumerWidget {
  const _TrackInfo({required this.item, required this.songId});
  final MediaItem item;
  final int? songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = songId != null && ref.watch(favoritesProvider.select((m) => m.containsKey(songId)));
    final accent = Theme.of(context).colorScheme.primary;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(item.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, color: AuroraColors.textSecondary)),
          if ((item.album ?? '').isNotEmpty)
            Text(item.album!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: AuroraColors.textSecondary.withValues(alpha: 0.7))),
        ]),
      ),
      IconButton(
        iconSize: 28,
        onPressed: songId == null ? null : () => ref.read(favoritesProvider.notifier).toggle(songId!),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, key: ValueKey(isFav), color: isFav ? accent : Colors.white),
        ),
      ),
    ]);
  }
}

class _Controls extends ConsumerWidget {
  const _Controls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.read(audioHandlerProvider);
    final state = ref.watch(playbackStateProvider).valueOrNull;
    final playing = state?.playing ?? false;
    final loading = state?.processingState == AudioProcessingState.loading ||
        state?.processingState == AudioProcessingState.buffering;
    final shuffle = (state?.shuffleMode ?? AudioServiceShuffleMode.none) != AudioServiceShuffleMode.none;
    final repeat = state?.repeatMode ?? AudioServiceRepeatMode.none;
    final accent = Theme.of(context).colorScheme.primary;

    void cycleRepeat() => handler.setRepeatMode(switch (repeat) {
          AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
          AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => AudioServiceRepeatMode.one,
          AudioServiceRepeatMode.one => AudioServiceRepeatMode.none,
        });

    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      IconButton(
        tooltip: shuffle ? 'Shuffle on'.tr : 'Shuffle off'.tr,
        icon: Icon(Icons.shuffle_rounded, color: shuffle ? accent : Colors.white70),
        onPressed: () => handler.setShuffleMode(shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all),
      ),
      IconButton(iconSize: 40, icon: const Icon(Icons.skip_previous_rounded), onPressed: handler.skipToPrevious),
      PressableScale(
        onTap: playing ? handler.pause : handler.play,
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent, AuroraColors.accent2]),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 28, spreadRadius: 1)],
          ),
          child: loading
              ? const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
              : PlayPauseIcon(playing: playing, size: 42),
        ),
      ),
      IconButton(iconSize: 40, icon: const Icon(Icons.skip_next_rounded), onPressed: handler.skipToNext),
      IconButton(
        tooltip: switch (repeat) {
          AudioServiceRepeatMode.one => 'Repeat one'.tr,
          AudioServiceRepeatMode.none => 'Repeat off'.tr,
          _ => 'Repeat all'.tr,
        },
        icon: Icon(
          repeat == AudioServiceRepeatMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
          color: repeat == AudioServiceRepeatMode.none ? Colors.white70 : accent,
        ),
        onPressed: cycleRepeat,
      ),
    ]);
  }
}

class _ActionsBar extends ConsumerWidget {
  const _ActionsBar({required this.lyricsOn, required this.onLyrics});
  final bool lyricsOn;
  final VoidCallback onLyrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.read(audioHandlerProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final speed = ref.watch(playbackStateProvider.select((s) => s.valueOrNull?.speed ?? 1.0));
    return GlassContainer(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        IconButton(tooltip: 'Lyrics'.tr, icon: Icon(Icons.lyrics_outlined, color: lyricsOn ? accent : Colors.white), onPressed: onLyrics),
        IconButton(tooltip: 'Playback speed'.tr, icon: Icon(Icons.speed_rounded, color: (speed - 1).abs() > 0.01 ? accent : Colors.white), onPressed: () => showSpeedSheet(context, ref)),
        StreamBuilder<SleepTimerState>(
          stream: handler.sleepState,
          builder: (_, snap) => IconButton(
            tooltip: 'Sleep timer'.tr,
            icon: Icon(Icons.bedtime_outlined, color: (snap.data?.active ?? false) ? accent : Colors.white),
            onPressed: () => showSleepTimerSheet(context, ref),
          ),
        ),
        IconButton(tooltip: 'Equalizer'.tr, icon: const Icon(Icons.equalizer_rounded), onPressed: () => pushPage(context, const EqualizerPage())),
        IconButton(
          tooltip: 'Audio output'.tr,
          icon: const Icon(Icons.speaker_group_outlined),
          onPressed: () async {
            final ok = await ref.read(mediaStoreProvider).openOutputSwitcher();
            if (!ok) toast('Audio output settings are not available on this device'.tr);
          },
        ),
        IconButton(tooltip: 'Queue'.tr, icon: const Icon(Icons.queue_music_rounded), onPressed: () => showQueueSheet(context)),
      ]),
    );
  }
}
