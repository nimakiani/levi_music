import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';

/// Cover art for a song id with a deterministic gradient placeholder when none exists.
class Artwork extends ConsumerWidget {
  const Artwork({super.key, required this.songId, required this.size, this.radius = 14, this.heroTag});
  final int? songId;
  final double size;
  final double radius;
  final String? heroTag;

  static const _palettes = [
    [Color(0xFFFF4D6D), Color(0xFF7C3AED)],
    [Color(0xFF38BDF8), Color(0xFF6366F1)],
    [Color(0xFF34D399), Color(0xFF0EA5E9)],
    [Color(0xFFFBBF24), Color(0xFFF43F5E)],
    [Color(0xFFA78BFA), Color(0xFFEC4899)],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = songId;
    final data = id == null ? null : ref.watch(artworkProvider(id)).valueOrNull;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final colors = _palettes[((id ?? 0).abs()) % _palettes.length];
    Widget child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: data == null
            ? DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colors[0].withValues(alpha: 0.85), colors[1].withValues(alpha: 0.85)]),
                ),
                child: Icon(Icons.music_note_rounded,
                    color: Colors.white.withValues(alpha: 0.7), size: size * 0.42),
              )
            : Image.memory(data,
                fit: BoxFit.cover,
                cacheWidth: (size * dpr).round().clamp(64, 900).toInt(),
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium),
      ),
    );
    if (heroTag != null) child = Hero(tag: heroTag!, child: child);
    return child;
  }
}
