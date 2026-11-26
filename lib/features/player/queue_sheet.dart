import 'package:levi/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/core/theme/app_theme.dart';
import 'package:levi/core/utils/nav.dart';
import 'package:levi/core/widgets/artwork.dart';
import 'package:levi/core/widgets/sheets.dart';

Future<void> showQueueSheet(BuildContext context) =>
    showGlassSheet(context, (_) => const _QueueBody(), heightFactor: 0.78);

class _QueueBody extends ConsumerWidget {
  const _QueueBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(queueStreamProvider).valueOrNull ?? const [];
    final current = ref.watch(playbackStateProvider.select((s) => s.valueOrNull?.queueIndex));
    final handler = ref.read(audioHandlerProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return Column(children: [
      SheetTitle(
        'Playing queue ({count})'.tr.replaceAll('{count}', '${queue.length}'),
        trailing: TextButton(
          onPressed: queue.isEmpty
              ? null
              : () async {
                  await handler.clearQueue();
                  if (context.mounted) Navigator.pop(context);
                  toast('Queue cleared'.tr);
                },
          child: Text('Clear'.tr),
        ),
      ),
      const Divider(height: 1),
      Expanded(
        child: queue.isEmpty
            ? Center(child: Text('The queue is empty'.tr, style: const TextStyle(color: AuroraColors.textSecondary)))
            : ReorderableListView.builder(
                buildDefaultDragHandles: false,
                itemCount: queue.length,
                onReorderItem: (oldIndex, newIndex) {
                  handler.moveQueueItem(oldIndex, newIndex);
                },
                itemBuilder: (context, i) {
                  final item = queue[i];
                  final isCurrent = i == current;
                  return Dismissible(
                    key: ValueKey('q-$i-${item.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red.withValues(alpha: 0.6),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: const Icon(Icons.delete_outline_rounded),
                    ),
                    onDismissed: (_) => handler.removeQueueItemAt(i),
                    child: ListTile(
                      onTap: () => handler.skipToQueueItem(i),
                      leading: Artwork(songId: item.extras?['songId'] as int?, size: 44, radius: 10),
                      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w600, color: isCurrent ? accent : Colors.white)),
                      subtitle: Text(item.artist ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AuroraColors.textSecondary)),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: const Icon(Icons.drag_handle_rounded, color: AuroraColors.textSecondary),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}
