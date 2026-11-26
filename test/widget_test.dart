import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levi/core/widgets/empty_state.dart';

void main() {
  testWidgets('EmptyState renders title, message and action', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: EmptyState(
        icon: Icons.music_note,
        title: 'No music yet',
        message: 'Add some songs to get started.',
        action: SizedBox(key: Key('action')),
      ),
    ));

    expect(find.text('No music yet'), findsOneWidget);
    expect(find.text('Add some songs to get started.'), findsOneWidget);
    expect(find.byKey(const Key('action')), findsOneWidget);
  });
}
