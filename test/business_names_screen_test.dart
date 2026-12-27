import 'dart:convert';

import 'package:employer_kariger_app/screens/auth/business_names_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'billing_drafts_test.dart' show harness, service, jsonResponse;

/// Business and legal name are compulsory (27 Dec 2026), also for employers
/// who signed up before.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('both names are needed before anything is saved', (tester) async {
    final saved = <Map<String, dynamic>>[];
    await tester.pumpWidget(
      harness(
        service((request) async {
          if (request.method == 'PUT') {
            saved.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response('{"message":"No"}', 500);
          }
          return jsonResponse({});
        }),
        const BusinessNamesScreen(),
      ),
    );

    final next = find.widgetWithText(FilledButton, 'Save and continue');
    await tester.tap(next);
    await tester.pump();
    expect(saved, isEmpty);
    expect(find.text('Enter your business or company name.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Jaipur Looms');
    await tester.tap(find.text('Same as business name'));
    await tester.pump();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(saved, [
      {'company_name': 'Jaipur Looms', 'legal_name': 'Jaipur Looms'},
    ]);

    // Refused by the server: still here, and the button works again.
    expect(find.byType(BusinessNamesScreen), findsOneWidget);
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
  });
}
