import 'package:flutter/material.dart';

import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/mini_player.dart';

/// Page frame for pushed screens: aurora background, transparent app bar and the same
/// floating mini player as the main shell.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({super.key, required this.title, required this.body, this.actions, this.showMiniPlayer = true});
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final bool showMiniPlayer;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis), actions: actions),
        body: Stack(children: [
          const Positioned.fill(child: AuroraBackground()),
          Positioned.fill(child: body),
          if (showMiniPlayer)
            Positioned(
              left: 12,
              right: 12,
              bottom: MediaQuery.paddingOf(context).bottom + 12,
              child: const MiniPlayer(),
            ),
        ]),
      );
}
