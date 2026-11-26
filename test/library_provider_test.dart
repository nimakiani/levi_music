import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levi/core/providers.dart';
import 'package:levi/features/library/library_provider.dart';

void main() {
  testWidgets('library init failure does not leave loading stuck on splash',
      (_) async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) => throw StateError('db is down')),
      ],
    );
    addTearDown(container.dispose);

    // Watching the provider starts its microtask-based initialization.
    container.listen(libraryProvider, (_, __) {});
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(libraryProvider);
    expect(state.loading, isFalse,
        reason: 'the splash gate must always be released');
    expect(state.error, isNotNull);
  });
}
