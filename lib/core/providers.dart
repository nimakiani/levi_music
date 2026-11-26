import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:levi/core/services/artwork_cache.dart';
import 'package:levi/core/services/audio_handler.dart';
import 'package:levi/core/services/media_store_service.dart';
import 'package:levi/core/utils/dominant_color.dart';
import 'package:levi/data/local/app_database.dart';

// Overridden in main() with real instances.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final audioHandlerProvider = Provider<AuroraAudioHandler>((ref) => throw UnimplementedError());
final artworkCacheProvider = Provider<ArtworkCache>((ref) => throw UnimplementedError());

final mediaStoreProvider = Provider<MediaStoreService>((ref) => MediaStoreService());

/// Selected bottom-navigation tab.
final shellTabProvider = StateProvider<int>((ref) => 0);

final artworkProvider = FutureProvider.autoDispose.family<Uint8List?, int>(
    (ref, id) => ref.watch(artworkCacheProvider).bytes(id));

final dominantColorProvider = FutureProvider.autoDispose.family<Color?, int>((ref, id) async {
  final bytes = await ref.watch(artworkProvider(id).future);
  return bytes == null ? null : dominantColor(bytes);
});

// ---- player streams ---------------------------------------------------------
final mediaItemProvider =
    StreamProvider<MediaItem?>((ref) => ref.watch(audioHandlerProvider).mediaItem);
final playbackStateProvider =
    StreamProvider<PlaybackState>((ref) => ref.watch(audioHandlerProvider).playbackState);
final queueStreamProvider =
    StreamProvider<List<MediaItem>>((ref) => ref.watch(audioHandlerProvider).queue);

final isPlayingProvider = Provider<bool>(
    (ref) => ref.watch(playbackStateProvider.select((s) => s.valueOrNull?.playing ?? false)));

final currentSongIdProvider = Provider<int?>(
    (ref) => ref.watch(mediaItemProvider).valueOrNull?.extras?['songId'] as int?);
