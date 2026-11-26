import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/features/library/library_provider.dart';

class PermissionPage extends ConsumerWidget {
  const PermissionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perm = ref.watch(libraryProvider.select((s) => s.permission));
    final permanent = perm == LibraryPermission.permanentlyDenied;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: AuroraBackground()),
        SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: GlassContainer(
                radius: 32,
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.library_music_rounded, size: 56),
                  const SizedBox(height: 18),
                  Text('Let LEVI find your music'.tr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(
                    'LEVI needs permission to read the audio files on your phone to build your library. It never accesses photos, videos or other files, and nothing is uploaded.\n\nNotification permission shows playback controls on your lock screen.'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AuroraColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: () => permanent ? openAppSettings() : ref.read(libraryProvider.notifier).requestAccess(),
                    child: Text(permanent ? 'Open app settings'.tr : 'Grant access'.tr),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
