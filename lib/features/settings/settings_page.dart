import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/format.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/glass.dart';
import 'package:levi/core/widgets/glass_scaffold.dart';
import 'package:levi/core/widgets/sheets.dart';
import 'package:levi/features/equalizer/equalizer_page.dart';
import 'package:levi/features/library/library_provider.dart';
import 'package:levi/features/library/library_selectors.dart';
import 'package:levi/features/settings/settings_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final lib = ref.watch(libraryProvider);
    final accent = Theme.of(context).colorScheme.primary;
    final mediaItem = ref.watch(mediaItemProvider).valueOrNull;
    final current = ref.watch(songsByIdProvider)[mediaItem?.extras?['songId']];

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(6, 8, 0, 8), child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w700, color: AuroraColors.textSecondary))),
            GlassContainer(radius: 22, child: Column(children: children)),
          ]),
        );

    return GlassScaffold(
      title: 'Settings',
      body: ListView(padding: EdgeInsets.only(bottom: 110 + MediaQuery.paddingOf(context).bottom), children: [
        section('Appearance'.tr, [
          ListTile(
            leading: const Icon(Icons.language_rounded),
            title: Text('Language'.tr),
            subtitle: Text(s.language == 'fa' ? 'Persian'.tr : 'English'.tr),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final code = await showGlassDialog<String>(
                context,
                Column(mainAxisSize: MainAxisSize.min, children: [
                  SheetTitle('Choose language'.tr),
                  for (final option in const [('en', 'English'), ('fa', 'Persian')])
                    ListTile(
                      title: Text(option.$2.tr),
                      trailing: s.language == option.$1
                          ? Icon(Icons.check_rounded, color: accent)
                          : null,
                      onTap: () => Navigator.pop(context, option.$1),
                    ),
                ]),
              );
              if (code != null) n.setLanguage(code);
            },
          ),
          SwitchListTile(title: Text('AMOLED black theme'.tr), subtitle: Text('Pure black background'.tr), value: s.amoled, onChanged: n.setAmoled),
          SwitchListTile(title: Text('Dynamic artwork colors'.tr), subtitle: Text('Now Playing takes its colors from the cover'.tr), value: s.dynamicColors, onChanged: n.setDynamicColors),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Accent color'.tr),
              const SizedBox(height: 10),
              Wrap(spacing: 12, children: [
                for (final c in accentChoices)
                  GestureDetector(
                    onTap: () => n.setAccent(c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: s.accent == c.toARGB32() ? Colors.white : Colors.transparent, width: 2.5)),
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
        section('Playback'.tr, [
          ListTile(leading: const Icon(Icons.all_inclusive_rounded), title: Text('Gapless playback'.tr), subtitle: Text('Always on: tracks in the queue are joined without gaps'.tr)),
          ListTile(leading: const Icon(Icons.blur_linear_rounded), title: Text('Crossfade'.tr), subtitle: Text('Not available: the audio engine used (just_audio) cannot overlap tracks'.tr)),
          SwitchListTile(title: Text('Tapping a song plays the whole list'.tr), subtitle: Text('Off: only the tapped song is queued'.tr), value: s.playAllOnTap, onChanged: n.setPlayAllOnTap),
          SwitchListTile(title: Text('Pause when headphones disconnect'.tr), value: s.pauseOnUnplug, onChanged: n.setPauseOnUnplug),
          ListTile(leading: const Icon(Icons.equalizer_rounded), title: Text('Equalizer'.tr), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => pushPage(context, const EqualizerPage())),
        ]),
        section('Library'.tr, [
          ListTile(
            leading: lib.scanning ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)) : const Icon(Icons.refresh_rounded),
            title: Text('Scan music library'.tr),
            subtitle: Text('${plural(ref.watch(visibleSongsProvider).length, 'song')} · ${plural(lib.duplicates, 'duplicate file')} hidden'),
            onTap: lib.scanning ? null : () async {
              await ref.read(libraryProvider.notifier).rescan();
              toast('Library updated'.tr);
            },
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text('Ignore tracks shorter than'.tr),
            trailing: DropdownButton<int>(
              value: s.minDurationSec,
              underline: const SizedBox.shrink(),
              dropdownColor: AuroraColors.surface,
              items: const [0, 15, 30, 60].map((v) => DropdownMenuItem(value: v, child: Text(v == 0 ? 'Off'.tr : '$v s'))).toList(),
              onChanged: (v) => n.setMinDuration(v ?? 15),
            ),
          ),
          ListTile(leading: const Icon(Icons.folder_off_outlined), title: Text('Excluded folders'.tr), subtitle: Text(plural(s.excluded.length, 'folder'.tr, 'folders'.tr)), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => pushPage(context, const _ExcludedFoldersPage())),
        ]),
        section('Audio quality'.tr, [
          ListTile(
            leading: const Icon(Icons.high_quality_rounded),
            title: Text(current == null ? 'No track loaded'.tr : current.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(current == null ? 'Play a song to see its format details'.tr : '${current.format} · ~${current.bitrateKbps} kbps average · ${formatBytes(current.size)}'),
          ),
        ]),
        section('Notifications'.tr, [
          ListTile(leading: const Icon(Icons.notifications_outlined), title: Text('Notification permission'.tr), subtitle: Text('Needed on Android 13+ to show playback controls'.tr), onTap: () async {
            final st = await Permission.notification.request();
            if (st.isPermanentlyDenied) await openAppSettings();
          }),
        ]),
        section('About'.tr, [
          ListTile(leading: Icon(Icons.graphic_eq_rounded, color: accent), title: const Text('LEVI'), subtitle: Text('Version 1.0.0 · Premium Android music player'.tr)),
        ]),

section('Developer'.tr, [
  ListTile(
    leading: const Icon(Icons.code_rounded),
    title: Text('Developer'.tr),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nima Kiani'.tr),
        const SizedBox(height: 4),
        Text(
          'Crafting the sound experience'.tr,
          style: const TextStyle(fontSize: 12, color: AuroraColors.textSecondary),
        ),
      ],
    ),
  ),
])])
    );
  }
}

class _ExcludedFoldersPage extends ConsumerWidget {
  const _ExcludedFoldersPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(allFoldersProvider);
    final excluded = ref.watch(settingsProvider.select((s) => s.excluded)).toSet();
    return GlassScaffold(
      title: 'Excluded folders'.tr,
      showMiniPlayer: false,
      body: ListView.builder(
        itemCount: folders.length,
        itemBuilder: (context, i) {
          final g = folders[i];
          return SwitchListTile(
            title: Text(g.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(g.subtitle, style: const TextStyle(color: AuroraColors.textSecondary)),
            value: excluded.contains(g.key),
            onChanged: (_) => ref.read(settingsProvider.notifier).toggleExcluded(g.key),
          );
        },
      ),
    );
  }
}
