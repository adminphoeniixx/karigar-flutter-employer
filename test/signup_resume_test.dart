import 'dart:convert';

import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:employer_kariger_app/controllers/employer_controllers.dart';
import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/screens/auth/registration_screen.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const draftKey = 'signup_draft_9000000003';

Future<void> openSignup(
  WidgetTester tester, {
  Map<String, dynamic> reference = const {},
}) async {
  final api = EmployerApiService(
    ApiClient(
      baseUrl: 'https://example.com/api/v1',
      client: MockClient(
        (request) async => http.Response(
          request.url.path.endsWith('/reference')
              ? jsonEncode(reference)
              : '{}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    ),
  );
  final auth = AuthController(api)..user = {'phone': '9000000003'};
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: auth,
      dashboard: DashboardController(api),
      jobs: JobsController(api),
      workers: WorkersController(api),
      profile: ProfileController(api),
      child: const MaterialApp(home: RegistrationScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('what is typed is kept when the app is left, before Continue', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await openSignup(tester);
    await tester.enterText(find.byType(TextField).first, 'Anil Sharma');

    // Home button or app switcher.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();

    final kept = (await SharedPreferences.getInstance()).getString(draftKey);
    expect(jsonDecode(kept!)['name'], 'Anil Sharma');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('the saved step and answers come back', (tester) async {
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'step': 1,
        'name': 'Anil Sharma',
        'hiring_as': 'business',
        'company': 'Sri Sai Constructions',
      }),
    });
    await openSignup(tester);

    expect(find.text('2/5'), findsOneWidget);
    expect(find.text('Sri Sai Constructions'), findsOneWidget);
  });

  testWidgets('step 4 still offers the saved industry’s skills', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'step': 3,
        'hiring_as': 'individual',
        'industry': 'Household & Domestic Help',
        'trades': ['Cook'],
      }),
    });
    await openSignup(
      tester,
      reference: {
        'job_categories': ['Weaving', 'Pottery'],
        'hiring_skills': {
          'Household & Domestic Help': ['Driver', 'Cook'],
        },
      },
    );

    expect(find.text('Driver'), findsOneWidget);
    expect(find.text('Cook'), findsOneWidget);
    expect(find.text('Weaving'), findsNothing);
  });
}
