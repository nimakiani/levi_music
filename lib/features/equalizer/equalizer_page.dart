import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/services/equalizer_controller.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/widgets/empty_state.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/glass_scaffold.dart';

class EqualizerPage extends ConsumerWidget {
  const EqualizerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eq = ref.read(audioHandlerProvider).equalizerController;
    return GlassScaffold(
      title: 'Equalizer'.tr,
      showMiniPlayer: false,
      body: StreamBuilder<bool>(
        stream: eq.ready,
        builder: (context, readySnap) {
          if (!(readySnap.data ?? false)) {
            return EmptyState(
              icon: Icons.equalizer_rounded,
              title: 'Start playing a song first'.tr,
              message: 'Android creates the audio effects only once a track is loaded. Play something, then come back.'.tr,
            );
          }
          return StreamBuilder<EqState>(
            stream: eq.state,
            builder: (context, snap) {
              final s = snap.data ?? eq.state.value;
              final accent = Theme.of(context).colorScheme.primary;
              final freqs = eq.frequencies;
              return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
                GlassContainer(
                  radius: 22,
                  child: SwitchListTile(
                    title: Text('Enable equalizer'.tr, style: const TextStyle(fontWeight: FontWeight.w600)),
                    value: s.enabled,
                    onChanged: eq.setEnabled,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final name in EqualizerController.presets)
                    ChoiceChip(
                      label: Text(name.tr),
                      selected: s.preset == name,
                      selectedColor: accent.withValues(alpha: 0.35),
                      onSelected: (_) => eq.setPreset(name),
                    ),
                ]),
                const SizedBox(height: 18),
                GlassContainer(
                  radius: 24,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                  child: SizedBox(
                    height: 240,
                    child: Row(children: [
                      for (var i = 0; i < s.gains.length; i++)
                        Expanded(
                          child: Column(children: [
                            Text('{value} dB'.tr.replaceAll('{value}', s.gains[i].toStringAsFixed(0)), style: const TextStyle(fontSize: 11, color: AuroraColors.textSecondary)),
                            Expanded(
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(activeTrackColor: accent, thumbColor: accent),
                                  child: Slider(
                                    min: eq.minDb,
                                    max: eq.maxDb,
                                    value: s.gains[i].clamp(eq.minDb, eq.maxDb).toDouble(),
                                    onChanged: s.enabled ? (v) => eq.setBand(i, v) : null,
                                  ),
                                ),
                              ),
                            ),
                            Text(i < freqs.length ? _hz(freqs[i]) : '', style: const TextStyle(fontSize: 11, color: AuroraColors.textSecondary)),
                          ]),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                _slider('Bass boost'.tr, s.bass, s.enabled ? eq.setBass : null),
                _slider('Treble'.tr, s.treble, s.enabled ? eq.setTreble : null),
                _slider('Loudness (up to +6 dB)'.tr, s.loudness, s.enabled ? eq.setLoudness : null),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Balance is not offered: the Android audio effects used here do not support it.'.tr,
                      style: const TextStyle(fontSize: 12, color: AuroraColors.textSecondary)),
                ),
              ]);
            },
          );
        },
      ),
    );
  }

  static String _hz(int f) => f >= 1000 ? '${(f / 1000).toStringAsFixed(f % 1000 == 0 ? 0 : 1)}k' : '$f';

  Widget _slider(String label, double v, ValueChanged<double>? onChanged) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GlassContainer(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Slider(value: v, onChanged: onChanged),
          ]),
        ),
      );
}
