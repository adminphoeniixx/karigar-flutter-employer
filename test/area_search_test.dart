import 'package:employer_kariger_app/widgets/searchable_option_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('different spellings of a place sound alike', () {
    expect(soundsLike('Musa Nagar').contains(soundsLike('Moosanagar')), isTrue);
    expect(soundsLike('Shivaji Nagar').contains(soundsLike('sivaji')), isTrue);
    expect(soundsLike('Vaishali').contains(soundsLike('waishali')), isTrue);
  });

  testWidgets('the area list finds a place spelt another way', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSearchableOptionSheet(
              context,
              title: 'Select area',
              values: const ['Akbarpur', 'Musa Nagar', 'Rasulabad'],
              allowCustom: true,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Moosanagar');
    await tester.pumpAndSettle();

    expect(find.text('Musa Nagar'), findsOneWidget);
    expect(find.text('Akbarpur'), findsNothing);
  });
}
