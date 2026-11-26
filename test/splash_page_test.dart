import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levi/features/splash/splash_page.dart';

void main() {
  testWidgets('SplashPage paints the launch composition', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    // Mid-intro: orb and wordmark are in, loader is about to appear.
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 950));

    expect(find.text('LEVI'), findsOneWidget);
    expect(find.byType(SplashPage), findsOneWidget);

    await expectLater(
      find.byType(SplashPage),
      matchesGoldenFile('goldens/splash_page.png'),
    );
  });
}
