import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EqState {
  const EqState({
    this.enabled = false,
    this.preset = 'Flat',
    this.gains = const [],
    this.bass = 0,
    this.treble = 0,
    this.loudness = 0,
  });

  final bool enabled;
  final String preset;
  final List<double> gains; // base gain (dB) per hardware band
  final double bass; // 0..1
  final double treble; // 0..1
  final double loudness; // 0..1 -> 0..6 dB LoudnessEnhancer

  EqState copyWith({
    bool? enabled,
    String? preset,
    List<double>? gains,
    double? bass,
    double? treble,
    double? loudness,
  }) =>
      EqState(
        enabled: enabled ?? this.enabled,
        preset: preset ?? this.preset,
        gains: gains ?? this.gains,
        bass: bass ?? this.bass,
        treble: treble ?? this.treble,
        loudness: loudness ?? this.loudness,
      );
}

/// Drives Android's real audio effects (Equalizer + LoudnessEnhancer) through just_audio's
/// AudioPipeline. Effects only exist once a source has been loaded, hence [attach].
class EqualizerController {
  EqualizerController({required this.prefs, required this.equalizer, required this.loudnessEffect}) {
    state = BehaviorSubject<EqState>.seeded(_load());
  }

  final SharedPreferences prefs;
  final AndroidEqualizer equalizer;
  final AndroidLoudnessEnhancer loudnessEffect;
  late final BehaviorSubject<EqState> state;
  final BehaviorSubject<bool> ready = BehaviorSubject<bool>.seeded(false);
  AndroidEqualizerParameters? _params;

  static const presets = ['Flat', 'Rock', 'Pop', 'Classical', 'Jazz', 'Electronic', 'Custom'];

  // Gain curves (dB) sampled at 5 points, interpolated to the device's band count.
  static const _curves = <String, List<double>>{
    'Flat': [0, 0, 0, 0, 0],
    'Rock': [5, 3, -1, 3, 5],
    'Pop': [-1, 2, 4, 2, -1],
    'Classical': [4, 3, -2, 3, 4],
    'Jazz': [3, 2, -2, 2, 4],
    'Electronic': [5, 3, 0, 2, 5],
  };

  static List<double> curveFor(String preset, int bands) {
    final c = _curves[preset] ?? _curves['Flat']!;
    if (bands <= 1) return List.filled(bands, c.first);
    return List.generate(bands, (i) {
      final pos = i / (bands - 1) * (c.length - 1);
      final lo = pos.floor(), hi = pos.ceil();
      return c[lo] + (c[hi] - c[lo]) * (pos - lo);
    });
  }

  List<int> get frequencies =>
      _params?.bands.map((b) => b.centerFrequency.round()).toList() ?? const [];
  double get minDb => _params?.minDecibels ?? -12;
  double get maxDb => _params?.maxDecibels ?? 12;

  EqState _load() {
    final gains = (prefs.getStringList('eq_gains') ?? const []).map(double.parse).toList();
    return EqState(
      enabled: prefs.getBool('eq_enabled') ?? false,
      preset: prefs.getString('eq_preset') ?? 'Flat',
      gains: gains,
      bass: prefs.getDouble('eq_bass') ?? 0,
      treble: prefs.getDouble('eq_treble') ?? 0,
      loudness: prefs.getDouble('eq_loudness') ?? 0,
    );
  }

  Future<void> _save() async {
    final s = state.value;
    await prefs.setBool('eq_enabled', s.enabled);
    await prefs.setString('eq_preset', s.preset);
    await prefs.setStringList('eq_gains', s.gains.map((e) => e.toString()).toList());
    await prefs.setDouble('eq_bass', s.bass);
    await prefs.setDouble('eq_treble', s.treble);
    await prefs.setDouble('eq_loudness', s.loudness);
  }

  /// Call once the player has loaded its first audio source.
  Future<void> attach() async {
    if (_params != null) return;
    try {
      _params = await equalizer.parameters;
      final n = _params!.bands.length;
      var s = state.value;
      if (s.gains.length != n) {
        s = s.copyWith(gains: curveFor(s.preset == 'Custom' ? 'Flat' : s.preset, n));
      }
      state.add(s);
      ready.add(true);
      await _apply();
    } catch (_) {
      ready.add(false);
    }
  }

  Future<void> _apply() async {
    final params = _params;
    if (params == null) return;
    final s = state.value;
    try {
      await equalizer.setEnabled(s.enabled);
      await loudnessEffect.setEnabled(s.enabled && s.loudness > 0);
      await loudnessEffect.setTargetGain(s.loudness * 6.0);
      final n = params.bands.length;
      for (var i = 0; i < n && i < s.gains.length; i++) {
        final f = n == 1 ? 0.0 : i / (n - 1);
        final low = math.pow(1 - f, 2).toDouble();
        final high = math.pow(f, 2).toDouble();
        final g = (s.gains[i] + s.bass * 8 * low + s.treble * 8 * high)
            .clamp(params.minDecibels, params.maxDecibels)
            .toDouble();
        await params.bands[i].setGain(g);
      }
    } catch (_) {/* effect unavailable on this device */}
  }

  Future<void> _update(EqState s) async {
    state.add(s);
    await _apply();
    await _save();
  }

  Future<void> setEnabled(bool v) => _update(state.value.copyWith(enabled: v));

  Future<void> setPreset(String name) {
    if (name == 'Custom') return _update(state.value.copyWith(preset: 'Custom'));
    final n = _params?.bands.length ?? state.value.gains.length;
    return _update(state.value.copyWith(preset: name, gains: curveFor(name, n)));
  }

  Future<void> setBand(int index, double db) {
    final g = List<double>.of(state.value.gains);
    if (index < 0 || index >= g.length) return Future.value();
    g[index] = db;
    return _update(state.value.copyWith(gains: g, preset: 'Custom'));
  }

  Future<void> setBass(double v) => _update(state.value.copyWith(bass: v));
  Future<void> setTreble(double v) => _update(state.value.copyWith(treble: v));
  Future<void> setLoudness(double v) => _update(state.value.copyWith(loudness: v));
}
