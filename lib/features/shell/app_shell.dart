import 'package:levi/core/l10n/app_strings.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/mini_player.dart';
import 'package:levi/features/home/home_page.dart';
import 'package:levi/features/library/library_page.dart';
import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/playlists/playlists_page.dart';
import 'package:levi/features/search/search_page.dart';
import 'package:levi/features/shell/permission_page.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StreamSubscription<String>? _errors;

  @override
  void initState() {
    super.initState();
    _errors = ref.read(audioHandlerProvider).errors.listen(toast);
  }

  @override
  void dispose() {
    _errors?.cancel();
    super.dispose();
  }

  static const _pages = [HomePage(), LibraryPage(), SearchPage(), PlaylistsPage()];
  static List<(IconData, String)> get _items => [
        (Icons.home_rounded, 'Home'.tr),
        (Icons.library_music_rounded, 'Library'.tr),
        (Icons.search_rounded, 'Search'.tr),
        (Icons.queue_music_rounded, 'Playlists'.tr),
      ];

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(libraryProvider.select((s) => (s.loading, s.permission)));
    if (lib.$1) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (lib.$2 != LibraryPermission.granted) return const PermissionPage();

    final tab = ref.watch(shellTabProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: AuroraBackground()),
        Positioned.fill(child: IndexedStack(index: tab, children: _pages)),
        Positioned(
          left: 12,
          right: 12,
          bottom: MediaQuery.paddingOf(context).bottom + 10,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const MiniPlayer(),
            const SizedBox(height: 8),
            GlassContainer(
              radius: 28,
              child: SizedBox(
                height: 64,
                child: Row(children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ref.read(shellTabProvider.notifier).state = i,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            color: tab == i ? accent.withValues(alpha: 0.2) : Colors.transparent,
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(_items[i].$1, size: 24, color: tab == i ? accent : AuroraColors.textSecondary),
                            const SizedBox(height: 2),
                            Text(_items[i].$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tab == i ? accent : AuroraColors.textSecondary)),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
