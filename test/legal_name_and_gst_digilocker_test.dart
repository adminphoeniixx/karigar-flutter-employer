import 'dart:convert';

import 'package:employer_kariger_app/core/business_name.dart';
import 'package:employer_kariger_app/core/push/push_router.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/screens/profile/order_history_screen.dart';
import 'package:employer_kariger_app/screens/profile/profile_edit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'billing_drafts_test.dart' show harness, service, jsonResponse;
import 'signup_resume_test.dart' show draftKey, openSignup;

const gstin = '22ABCDE1234F1ZA';

/// The KYC API with a business type asking for [documents].
Future<http.Response> Function(http.Request) kycApi({
  required List<String> documents,
  Map<String, dynamic> gst = const {},
  Map<String, dynamic> aadhaar = const {},
  Map<String, dynamic>? kyc,
}) => (request) async {
  if (request.url.path.endsWith('/reference')) {
    return jsonResponse({
      'verification': {
        'business_types': [
          {'key': 'x', 'label': 'Business X', 'documents': documents},
        ],
        'documents': [
          {'key': 'gst', 'label': 'GST certificate', 'number_field': 'gstin'},
          {'key': 'aadhaar', 'label': 'Aadhaar'},
        ],
      },
    });
  }
  return jsonResponse({
    'business': {
      'business_type': 'x',
      'legal_name': 'Rare Threads LLP',
      'registered_address': 'Noida',
    },
    'kyc': kyc,
    'digilocker': aadhaar,
    'digilocker_gst': gst,
  });
};

Future<void> openKyc(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler,
) async {
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(harness(service(handler), const KycScreen()));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a business name is a name, as on the server', () {
    for (final bad in [
      '',
      'a',
      'shop0189@example.com',
      '9876543210',
      '+91 98765-43210',
      'https://shop.example.com',
      'www.shop.in',
    ]) {
      expect(companyNameProblem(bad), isNotNull, reason: bad);
      expect(legalNameProblem(bad), isNotNull, reason: bad);
    }
    for (final good in [
      '99 Store',
      'श्री साई',
      'M/s A. K. & Sons',
      'Cafe @ 42',
    ]) {
      expect(companyNameProblem(good), isNull, reason: good);
      expect(legalNameProblem(good), isNull, reason: good);
    }
  });

  testWidgets('sign-up step 2 stops without a legal name', (tester) async {
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'step': 1,
        'name': 'Anil Sharma',
        'hiring_as': 'business',
        'company': 'Sri Sai Constructions',
        'industry': 'Manufacturing',
      }),
    });
    await openSignup(tester);
    expect(find.text('Legal name *'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('2/5'), findsOneWidget);
    expect(
      find.textContaining('Enter the legal name, as on your GST'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Same as business name'));
    await tester.tap(find.text('Same as business name'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('3/5'), findsOneWidget);
  });

  for (final individual in [true, false]) {
    testWidgets('Edit profile, individual: $individual', (tester) async {
      Map<String, dynamic>? sent;
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(
          service((request) async {
            if (request.method != 'GET') {
              sent = jsonDecode(request.body) as Map<String, dynamic>;
            }
            return jsonResponse({
              'data': {
                'id': 1,
                'name': 'Anil',
                'hiring_as': individual ? 'individual' : 'business',
                'company_name': individual ? null : 'Sri Sai',
                'address': 'Shop 4, Main Road',
              },
            });
          }),
          const ProfileEditScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Legal name *'),
        individual ? findsNothing : findsOneWidget,
      );
      await tester.tap(find.text('Save Profile'));
      await tester.pump();
      // A business is stopped; a household has nothing to name and saves.
      expect(sent == null, !individual);
      expect(sent?.containsKey('legal_name') ?? false, isFalse);
      // The address is shown, and goes back as it was.
      expect(find.text('Shop 4, Main Road'), findsOneWidget);
      if (individual) expect(sent?['address'], 'Shop 4, Main Road');
      await tester.pumpAndSettle();
    });
  }

  testWidgets('GST button needs the consent and a number, and sends both', (
    tester,
  ) async {
    Map<String, dynamic>? sent;
    final api = kycApi(
      documents: ['gst'],
      gst: {'available': true, 'consent_text': 'I consent.', 'verified': false},
    );
    await openKyc(tester, (request) async {
      if (request.url.path.endsWith('/digilocker/gst')) {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({'message': 'DigiLocker is busy.'}, 422);
      }
      return api(request);
    });
    final button = find.ancestor(
      of: find.text('Verify GST with DigiLocker'),
      matching: find.byWidgetPredicate((w) => w is OutlinedButton),
    );
    bool enabled() => tester.widget<OutlinedButton>(button).enabled;
    expect(enabled(), isFalse);

    await tester.tap(find.text('I consent.'));
    await tester.pump();
    expect(enabled(), isFalse);

    await tester.enterText(find.byType(TextField).last, gstin);
    await tester.pump();
    expect(enabled(), isTrue);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(sent, {'gstin': gstin, 'consent': true, 'business_type': 'x'});
    expect(find.text('DigiLocker is busy.'), findsOneWidget);
  });

  testWidgets('a fetched GST number needs no photo, another number does', (
    tester,
  ) async {
    await openKyc(
      tester,
      kycApi(
        documents: ['gst'],
        gst: {
          'available': true,
          'consent_text': 'I consent.',
          'verified': true,
          'gstin': gstin,
          'legal_name': 'Rare Threads LLP',
        },
      ),
    );
    await tester.enterText(find.byType(TextField).last, gstin);
    await tester.pump();
    expect(
      find.text('GST verified with DigiLocker. No photo needed.'),
      findsOneWidget,
    );
    expect(find.text('Add a photo or PDF *'), findsNothing);

    await tester.enterText(find.byType(TextField).last, '09AAACH7409R1ZZ');
    await tester.pump();
    expect(find.text('Add a photo or PDF *'), findsOneWidget);
  });

  testWidgets(
    'an Aadhaar verified in DigiLocker submits without number or photo',
    (tester) async {
      await openKyc(
        tester,
        kycApi(
          documents: ['aadhaar'],
          aadhaar: {'verified': true, 'masked_aadhaar': 'XXXX XXXX 2346'},
        ),
      );
      expect(find.text('XXXX XXXX 2346'), findsOneWidget);
      expect(find.text('Add a photo or PDF *'), findsNothing);

      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      // Uploads go past the mock client, so the test server's 400 is the proof
      // that the form was sent instead of asking for a number or a photo.
      expect(find.textContaining('Request failed (400)'), findsOneWidget);
    },
  );

  for (final (status, missing, offered) in [
    ('pending', false, true),
    ('pending', true, false),
    ('verified', false, false),
  ]) {
    testWidgets('DigiLocker on a $status KYC, Aadhaar missing: $missing', (
      tester,
    ) async {
      await openKyc(
        tester,
        kycApi(
          documents: ['aadhaar'],
          aadhaar: {'available': true, 'verified': false},
          kyc: {
            'status': status,
            'documents': [
              {'type': 'aadhaar', 'label': 'Aadhaar', 'missing': missing},
            ],
          },
        ),
      );
      expect(
        find.text('Verify with DigiLocker'),
        offered ? findsOneWidget : findsNothing,
      );
    });
  }

  test('an invoice notification opens the order history', () async {
    final api = service((_) async => jsonResponse({}));
    expect(
      await screenForNotification({
        'type': 'invoice.ready',
        'invoice_id': '41',
        'url': '/invoices/41',
      }, api),
      isA<OrderHistoryScreen>(),
    );
  });
}
