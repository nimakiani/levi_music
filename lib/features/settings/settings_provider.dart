import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';

class SettingsState {
  const SettingsState({
    required this.accent,
    required this.amoled,
    required this.dynamicColors,
    required this.playAllOnTap,
    required this.pauseOnUnplug,
    required this.minDurationSec,
    required this.excluded,
    required this.language,
  });

  final int accent;
  final bool amoled;
  final bool dynamicColors;
  final bool playAllOnTap;
  final bool pauseOnUnplug;
  final int minDurationSec;
  final List<String> excluded;
  final String language;

  Color get accentColor => Color(accent);

  SettingsState copyWith({
    int? accent,
    bool? amoled,
    bool? dynamicColors,
    bool? playAllOnTap,
    bool? pauseOnUnplug,
    int? minDurationSec,
    List<String>? excluded,
    String? language,
  }) =>
      SettingsState(
        accent: accent ?? this.accent,
        amoled: amoled ?? this.amoled,
        dynamicColors: dynamicColors ?? this.dynamicColors,
        playAllOnTap: playAllOnTap ?? this.playAllOnTap,
        pauseOnUnplug: pauseOnUnplug ?? this.pauseOnUnplug,
        minDurationSec: minDurationSec ?? this.minDurationSec,
        excluded: excluded ?? this.excluded,
        language: language ?? this.language,
      );
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    final p = ref.read(prefsProvider);
    return SettingsState(
      accent: p.getInt('accent') ?? accentChoices.first.toARGB32(),
      amoled: p.getBool('amoled') ?? false,
      dynamicColors: p.getBool('dynamicColors') ?? true,
      playAllOnTap: p.getBool('playAllOnTap') ?? true,
      pauseOnUnplug: p.getBool('pauseOnUnplug') ?? true,
      minDurationSec: p.getInt('minDurationSec') ?? 15,
      excluded: p.getStringList('excluded') ?? const [],
      language: p.getString('language') ??
          (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'fa' ? 'fa' : 'en'),
    );
  }

  void setAccent(Color c) {
    ref.read(prefsProvider).setInt('accent', c.toARGB32());
    state = state.copyWith(accent: c.toARGB32());
  }

  void setAmoled(bool v) {
    ref.read(prefsProvider).setBool('amoled', v);
    state = state.copyWith(amoled: v);
  }

  void setDynamicColors(bool v) {
    ref.read(prefsProvider).setBool('dynamicColors', v);
    state = state.copyWith(dynamicColors: v);
  }

  void setPlayAllOnTap(bool v) {
    ref.read(prefsProvider).setBool('playAllOnTap', v);
    state = state.copyWith(playAllOnTap: v);
  }

  void setPauseOnUnplug(bool v) {
    ref.read(prefsProvider).setBool('pauseOnUnplug', v);
    state = state.copyWith(pauseOnUnplug: v);
  }

  void setMinDuration(int sec) {
    ref.read(prefsProvider).setInt('minDurationSec', sec);
    state = state.copyWith(minDurationSec: sec);
  }

  void setLanguage(String code) {
    ref.read(prefsProvider).setString('language', code);
    state = state.copyWith(language: code);
  }

  void toggleExcluded(String folder) {
    final list = List<String>.of(state.excluded);
    list.contains(folder) ? list.remove(folder) : list.add(folder);
    ref.read(prefsProvider).setStringList('excluded', list);
    state = state.copyWith(excluded: list);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
