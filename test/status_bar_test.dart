import 'package:employer_kariger_app/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 28 Dec 2026: the time and battery were white on the cream sign-in page.
void main() {
  for (final (name, icons) in [
    ('light', Brightness.dark),
    ('dark', Brightness.light),
  ]) {
    testWidgets('time and battery show on a $name page', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: name == 'dark' ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            appBar: AppBar(backgroundColor: Colors.transparent),
            body: const SizedBox(),
          ),
        ),
      );
      await tester.pump();
      final bars = SystemChrome.latestStyle;
      expect(bars?.statusBarIconBrightness, icons);
      expect(bars?.systemNavigationBarIconBrightness, icons);
      expect(
        ThemeData.estimateBrightnessForColor(bars!.systemNavigationBarColor!),
        isNot(icons),
      );
    });
  }
}
