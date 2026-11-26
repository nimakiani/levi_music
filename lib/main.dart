import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:levi/app.dart';
import 'package:levi/core/providers.dart';
import 'package:levi/core/services/artwork_cache.dart';
import 'package:levi/core/services/audio_handler.dart';
import 'package:levi/core/services/media_store_service.dart';
import 'package:levi/data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final prefs = await SharedPreferences.getInstance();
  final db = await AppDatabase.open();
  final artwork = ArtworkCache(MediaStoreService());

  // The handler lives in audio_service's foreground service: it keeps playing without the UI.
  final handler = await AudioService.init(
    builder: () => AuroraAudioHandler(db: db, prefs: prefs, artwork: artwork),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'dev.levi.levi.playback',
      androidNotificationChannelName: 'LEVI playback',
    ),
  );
  try {
    if (handler.mediaItem.value == null) await handler.restoreLastSession();
  } catch (_) {/* a missing/corrupt last queue must never block start-up */}

  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      audioHandlerProvider.overrideWithValue(handler),
      artworkCacheProvider.overrideWithValue(artwork),
    ],
    child: const AuroraApp(),
  ));
}
