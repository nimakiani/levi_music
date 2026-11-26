import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';

class SeekBar extends ConsumerStatefulWidget {
  const SeekBar({super.key, required this.duration});
  final Duration? duration;

  @override
  ConsumerState<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final handler = ref.read(audioHandlerProvider);
    final total = (widget.duration ?? Duration.zero).inMilliseconds.toDouble();
    return StreamBuilder<Duration>(
      stream: handler.positionStream,
      builder: (context, snap) {
        final pos = (snap.data ?? Duration.zero).inMilliseconds.toDouble();
        final value = (_drag ?? pos).clamp(0.0, total <= 0 ? 1.0 : total).toDouble();
        final elapsed = Duration(milliseconds: value.round());
        final remaining = Duration(milliseconds: (total - value).clamp(0.0, double.infinity).round());
        const label = TextStyle(fontSize: 12.5, color: AuroraColors.textSecondary, fontFeatures: [FontFeature.tabularFigures()]);
        return Column(children: [
          Slider(
            value: value,
            max: total <= 0 ? 1.0 : total,
            onChanged: total <= 0 ? null : (v) => setState(() => _drag = v),
            onChangeEnd: (v) {
              handler.seek(Duration(milliseconds: v.round()));
              setState(() => _drag = null);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(formatDuration(elapsed), style: label),
              Text('-${formatDuration(remaining)}', style: label),
            ]),
          ),
        ]);
      },
    );
  }
}
