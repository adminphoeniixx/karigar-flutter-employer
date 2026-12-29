import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'billing_drafts_test.dart' show harness, jsonResponse, service;

/// 28 Dec 2026: a shop with no GST number could not finish signing up in the
/// app; the website always had "I don't have this".
void main() {
  Future<void> open(
    WidgetTester tester, {
    Map<String, dynamic>? kyc,
    bool optional = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final api = service((request) async {
      return jsonResponse(
        request.url.path.endsWith('/reference')
            ? {
                'verification': {
                  'business_types': [
                    {
                      'key': 'x',
                      'label': 'Business X',
                      'documents': ['gst'],
                    },
                  ],
                  'documents': [
                    {
                      'key': 'gst',
                      'label': 'GST certificate',
                      'number_field': 'gstin',
                      'optional': optional,
                      'alternates': [
                        {'key': 'udyam', 'label': 'Udyam registration'},
                        {'key': 'other', 'label': 'Other business proof'},
                      ],
                    },
                  ],
                },
              }
            : {
                'business': {
                  'business_type': 'x',
                  'legal_name': 'Rare Threads',
                  'registered_address': 'Noida',
                },
                'kyc': kyc,
              },
      );
    });
    await tester.pumpWidget(harness(api, const KycScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
  }

  testWidgets('another document can be chosen instead of the GST', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('GST certificate number *'), findsOneWidget);
    await tester.tap(find.text("I don't have a GST"));
    await tester.pumpAndSettle();
    expect(find.text('GST certificate number *'), findsNothing);
    expect(find.text('Verify GST with DigiLocker'), findsNothing);

    await submit(tester);
    expect(
      find.text('Choose the document you are sending instead.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Choose one').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Udyam registration').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'UDYAM-UP-01-0000001');
    await submit(tester);
    expect(
      find.text('Upload a photo of the document you are sending instead.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('an optional GST can be left empty, a typed one needs its photo', (
    tester,
  ) async {
    await open(tester, optional: true);
    expect(find.text('(optional)'), findsOneWidget);
    expect(find.text('GST certificate number'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '29AAFCS1234K1Z8');
    await submit(tester);
    expect(
      find.text('Upload a photo or PDF of GST certificate.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '');
    await submit(tester);
    expect(find.textContaining('Upload a photo'), findsNothing);
    expect(find.textContaining('Enter GST'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('"I don\'t have a GST" on an optional GST asks for nothing else', (
    tester,
  ) async {
    await open(tester, optional: true);
    await tester.tap(find.text("I don't have a GST"));
    await tester.pumpAndSettle();
    await submit(tester);
    expect(find.textContaining('you are sending instead.'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('sent back by an admin: the choice and its photo are kept', (
    tester,
  ) async {
    await open(
      tester,
      kyc: {
        'status': 'rejected',
        'documents': [
          {
            'type': 'gst',
            'missing': true,
            'alternate': {
              'type': 'udyam',
              'label': 'Udyam registration',
              'has_file': true,
            },
          },
        ],
      },
    );
    expect(find.text('Udyam registration'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'UDYAM-UP-01-0000001');
    await submit(tester);
    // Nothing more is asked for (the upload itself does not go through the
    // test client).
    expect(find.textContaining('you are sending instead.'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });
}
