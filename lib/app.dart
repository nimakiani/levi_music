import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/l10n/app_strings.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/features/settings/settings_provider.dart';
import 'package:levi/features/splash/splash_gate.dart';

class AuroraApp extends ConsumerWidget {
  const AuroraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final locale = Locale(s.language);
    AppStrings.currentLocale = locale;
    return MaterialApp(
      title: 'LEVI',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      locale: locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(accent: s.accentColor, amoled: s.amoled),
      home: const SplashGate(),
    );
  }
}
