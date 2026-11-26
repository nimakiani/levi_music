import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/services/audio_handler.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/sheets.dart';

// ---------------------------------------------------------------- sleep timer
Future<void> showSleepTimerSheet(BuildContext context, WidgetRef ref) {
  final handler = ref.read(audioHandlerProvider);
  return showGlassSheet(context, (ctx) {
    void start(Duration d) {
      handler.startSleepTimer(d);
      Navigator.pop(ctx);
      toast('Music will stop in {time}'.tr.replaceAll('{time}', formatTotal(d)));
    }

    return StreamBuilder<SleepTimerState>(
      stream: handler.sleepState,
      builder: (_, snap) {
        final st = snap.data ?? const SleepTimerState();
        return Column(mainAxisSize: MainAxisSize.min, children: [
          SheetTitle('Sleep timer'.tr),
          if (st.active)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(alignment: Alignment.centerLeft, child: _Countdown(state: st)),
            ),
          for (final m in const [15, 30, 45, 60])
            SheetAction(icon: Icons.bedtime_outlined, label: '{count} minutes'.tr.replaceAll('{count}', '$m'), onTap: () => start(Duration(minutes: m))),
          SheetAction(
            icon: Icons.tune_rounded,
            label: 'Custom…'.tr,
            onTap: () async {
              Navigator.pop(ctx);
              final minutes = await showGlassDialog<int>(context, const _CustomMinutes());
              if (minutes != null) {
                handler.startSleepTimer(Duration(minutes: minutes));
                toast('Music will stop in {time}'.tr.replaceAll('{time}', formatTotal(Duration(minutes: minutes))));
              }
            },
          ),
          SheetAction(
            icon: Icons.music_off_outlined,
            label: 'End of current track'.tr,
            onTap: () {
              handler.sleepAtEndOfTrack();
              Navigator.pop(ctx);
              toast('Music will stop after this track'.tr);
            },
          ),
          if (st.active)
            SheetAction(
              icon: Icons.timer_off_outlined,
              label: 'Turn off timer'.tr,
              color: Colors.redAccent,
              onTap: () {
                handler.cancelSleepTimer();
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 8),
        ]);
      },
    );
  });
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.state});
  final SleepTimerState state;

  @override
  Widget build(BuildContext context) {
    if (state.endOfTrack) {
      return Text('Stops at the end of this track'.tr, style: const TextStyle(color: AuroraColors.textSecondary));
    }
    return StreamBuilder<int>(
      stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
      builder: (_, __) {
        final left = state.endsAt?.difference(DateTime.now()) ?? Duration.zero;
        return Text('Stops in {time}'.tr.replaceAll('{time}', formatDuration(left.isNegative ? Duration.zero : left)),
            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600));
      },
    );
  }
}

class _CustomMinutes extends StatefulWidget {
  const _CustomMinutes();

  @override
  State<_CustomMinutes> createState() => _CustomMinutesState();
}

class _CustomMinutesState extends State<_CustomMinutes> {
  double _v = 20;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Custom sleep timer'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        Text('{count} minutes'.tr.replaceAll('{count}', '${_v.round()}'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        Slider(value: _v, min: 5, max: 180, divisions: 35, onChanged: (v) => setState(() => _v = v)),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          FilledButton(onPressed: () => Navigator.pop(context, _v.round()), child: Text('Start'.tr)),
        ]),
      ]);
}

// ---------------------------------------------------------------- speed
Future<void> showSpeedSheet(BuildContext context, WidgetRef ref) {
  return showGlassSheet(context, (ctx) => const _SpeedBody());
}

class _SpeedBody extends ConsumerWidget {
  const _SpeedBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(playbackStateProvider.select((s) => s.valueOrNull?.speed ?? 1.0));
    final handler = ref.read(audioHandlerProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SheetTitle('Playback speed'.tr),
      Text('${speed.toStringAsFixed(2)}x', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
      Slider(value: speed.clamp(0.5, 2.0).toDouble(), min: 0.5, max: 2.0, divisions: 30, onChanged: handler.setSpeed),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
            ChoiceChip(
              label: Text('${s}x'),
              selected: (speed - s).abs() < 0.01,
              selectedColor: accent.withValues(alpha: 0.35),
              onSelected: (_) => handler.setSpeed(s),
            ),
        ]),
      ),
    ]);
  }
}
