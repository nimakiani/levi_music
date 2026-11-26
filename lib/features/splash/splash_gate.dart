import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/shell/app_shell.dart';
import 'package:levi/features/splash/splash_page.dart';

/// Shows the animated splash until both a minimum display time has passed and
/// the cached library is ready, then cross-fades into the app shell.
class SplashGate extends ConsumerStatefulWidget {
  const SplashGate({super.key});

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate> {
  static const _minimumDisplay = Duration(milliseconds: 3000);
  /// Last-resort escape hatch: never trap the user on the splash screen, even
  /// if a future startup step stalls before it can update the library state.
  static const _maximumDisplay = Duration(seconds: 6);

  Timer? _timer;
  Timer? _fallbackTimer;
  bool _minimumElapsed = false;
  bool _fallbackElapsed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_minimumDisplay, () {
      if (mounted) setState(() => _minimumElapsed = true);
    });
    _fallbackTimer = Timer(_maximumDisplay, () {
      if (mounted) setState(() => _fallbackElapsed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final libraryReady = !ref.watch(libraryProvider.select((s) => s.loading));
    final showSplash = !_minimumElapsed || (!libraryReady && !_fallbackElapsed);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 720),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.045, end: 1).animate(curved),
            child: child,
          ),
        );
      },
      child: showSplash
          ? const SplashPage(key: ValueKey('splash'))
          : const AppShell(key: ValueKey('shell')),
    );
  }
}
