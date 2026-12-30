import 'dart:convert';

import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:employer_kariger_app/controllers/employer_controllers.dart';
import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/screens/auth/registration_screen.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 28 Dec 2026: sign-up ends with the documents, "Skip for now" is gone.
const answers = {
  'step': 4,
  'name': 'Naina Kapoor',
  'hiring_as': 'business',
  'company': 'Rare Threads',
  'legal_name': 'Naina Kapoor',
  'industry': 'Manufacturing',
  'state': 'Uttar Pradesh',
  'city': 'Noida',
  'area': 'Sector 63',
  'trades': ['Tailoring'],
  'pan': 'AAACH7409R',
};

Future<List<http.Request>> openLastStep(
  WidgetTester tester, {
  Map<String, dynamic>? draft = answers,
  Map<String, dynamic> kyc = const {'kyc': null, 'kyc_needed': true},
  Map<String, dynamic> user = const {},
  Map<String, dynamic> profile = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    if (draft != null) 'signup_draft_9000000003': jsonEncode(draft),
  });
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final saves = <http.Request>[];
  final api = EmployerApiService(
    ApiClient(
      baseUrl: 'https://example.com/api/v1',
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'PUT') saves.add(request);
        return http.Response(
          path.endsWith('/kyc')
              ? jsonEncode(kyc)
              : path.endsWith('/profile') && request.method == 'GET'
              ? jsonEncode({'data': profile})
              : request.method == 'PUT'
              // Stops before Home, which needs the whole server.
              ? jsonEncode({'message': 'stop here'})
              : '{}',
          request.method == 'PUT' ? 500 : 200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    ),
  );
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: AuthController(api)..user = {'phone': '9000000003', ...user},
      dashboard: DashboardController(api),
      jobs: JobsController(api),
      workers: WorkersController(api),
      profile: ProfileController(api),
      child: const MaterialApp(home: RegistrationScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return saves;
}

void main() {
  testWidgets('no way to skip, for a business or a household', (tester) async {
    for (final hiringAs in ['business', 'individual']) {
      await openLastStep(tester, draft: {...answers, 'hiring_as': hiringAs});
      expect(find.text('5/5'), findsOneWidget);
      expect(find.text('Verify & Finish'), findsOneWidget);
      expect(find.textContaining('Skip'), findsNothing);
      expect(find.textContaining('later'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('GST or PAN first, then the documents; back does not finish', (
    tester,
  ) async {
    var saves = await openLastStep(tester, draft: {...answers, 'pan': ''});
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a GST number or the business PAN.'),
      findsOneWidget,
    );
    expect(find.byType(KycScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());

    saves = await openLastStep(tester);
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();
    expect(find.byType(KycScreen), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(
      find.textContaining('Send your documents to finish'),
      findsOneWidget,
    );
    expect(saves, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('only a GST number typed: its PAN goes on to the documents', (
    tester,
  ) async {
    await openLastStep(
      tester,
      draft: {...answers, 'pan': '', 'gstin': '29AAFCS1234K1Z8'},
    );
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();
    final screen = tester.widget<KycScreen>(find.byType(KycScreen));
    expect(screen.initialNumbers['gst'], '29AAFCS1234K1Z8');
    expect(screen.initialNumbers['pan'], 'AAFCS1234K');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('"I don\'t have a GST" closes the box, the PAN is enough', (
    tester,
  ) async {
    await openLastStep(tester);
    await tester.tap(find.text("I don't have a GST"));
    await tester.pumpAndSettle();
    expect(
      find.text('That is fine. Enter your business PAN and continue.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('documents sent: saved without the legal name they fixed', (
    tester,
  ) async {
    final saves = await openLastStep(
      tester,
      kyc: {
        'kyc_needed': false,
        'kyc': {'status': 'pending'},
        'gstin': '09BBBCH7409R1ZZ',
      },
    );
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();

    final body = jsonDecode(saves.single.body) as Map;
    expect(body['hiring_as'], 'business');
    expect(body.containsKey('legal_name'), isFalse);
    // Another business's PAN than the GST number sent: refused by the server.
    expect(body.containsKey('pan_number'), isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('verification switched off asks for nothing', (tester) async {
    final saves = await openLastStep(
      tester,
      draft: {...answers, 'pan': ''},
      kyc: {'kyc': null, 'kyc_needed': false},
    );
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();
    expect(
      (jsonDecode(saves.single.body) as Map)['legal_name'],
      'Naina Kapoor',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('a form filled on the website opens on the documents step', (
    tester,
  ) async {
    await openLastStep(
      tester,
      draft: null,
      user: {'hiring_as': 'business', 'kyc_needed': true},
      profile: {
        'name': 'Naina Kapoor',
        'hiring_as': 'business',
        'company_name': 'Rare Threads',
        'legal_name': 'Naina Kapoor',
        'industry': 'Manufacturing',
        'state': 'Uttar Pradesh',
        'city': 'Noida',
        'area': 'Sector 63',
        'hiring_categories': ['Tailoring'],
        'pan_number': 'AAACH7409R',
      },
    );
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('AAACH7409R'), findsOneWidget);
    await tester.tap(find.text('Verify & Finish'));
    await tester.pumpAndSettle();
    expect(find.byType(KycScreen), findsOneWidget);
  });

  test('the app stays on sign-up while the documents are owed', () {
    const user = {'hiring_as': 'business', 'company_name': 'Rare Threads'};
    expect(employerNeedsRegistration({...user, 'kyc_needed': true}), isTrue);
    expect(employerNeedsRegistration({...user, 'kyc_needed': false}), isFalse);
    expect(employerNeedsRegistration(user), isFalse);
  });
}
