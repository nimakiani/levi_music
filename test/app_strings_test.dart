import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:levi/core/l10n/app_strings.dart';

void main() {
  tearDown(() => AppStrings.currentLocale = const Locale('en'));

  test('English falls back to the source strings', () {
    AppStrings.currentLocale = const Locale('en');
    expect('Settings'.tr, 'Settings');
    expect('Unknown title'.tr, 'Unknown title');
  });

  test('Persian translates UI strings and placeholders', () {
    AppStrings.currentLocale = const Locale('fa');
    expect('Settings'.tr, 'تنظیمات');
    expect('Language'.tr, 'زبان');
    expect('{count} songs'.tr.replaceAll('{count}', '3'), '3 آهنگ');
    expect('No results for "{query}"'.tr.replaceAll('{query}', 'x'), contains('x'));
  });
}
