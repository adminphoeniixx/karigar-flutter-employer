import 'dart:convert';

import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:employer_kariger_app/controllers/employer_controllers.dart';
import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/jobs/post_job_screen.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> openForm(
  WidgetTester tester,
  Widget form,
  void Function(http.Request) onRequest,
) async {
  tester.view.physicalSize = const Size(1080, 12000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final api = EmployerApiService(
    ApiClient(
      baseUrl: 'https://example.com/api/v1',
      client: MockClient((request) async {
        onRequest(request);
        return http.Response(
          jsonEncode(
            request.method == 'PUT' ? {'message': 'Job updated.'} : {},
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    ),
  );
  await tester.pumpWidget(
    AppScope(
      api: api,
      auth: AuthController(api),
      dashboard: DashboardController(api),
      jobs: JobsController(api),
      workers: WorkersController(api),
      profile: ProfileController(api),
      child: MaterialApp(home: form),
    ),
  );
  await tester.pumpAndSettle();
}

Json job([Json extra = const {}]) => {
  'id': 21,
  'title': 'Block Printer',
  'description': 'Prints fabric.',
  'category': 'Block Printing',
  'state': 'Rajasthan',
  'city': 'Jaipur',
  'area': 'Malviya Nagar',
  'wage_min': 18000,
  'vacancies': 2,
  'status': 'active',
  'published_at': '2026-11-28T09:00:00Z',
  'contact_mode': 'apply',
  'contact_name': 'Ramesh',
  'contact_designation': 'Owner',
  'contact_phone': '9876543210',
  'contact_company': 'Ramesh Textiles',
  'contact_email': 'hr@ramesh.in',
  'contact_address': '12 Industrial Area, Jaipur',
  'experience_min': 2,
  'experience_max': 5,
  'age_min': 21,
  'age_max': 40,
  'incentive_min': 1000,
  'incentive_max': 2500,
  'incentive_type': 'Overtime',
  'shift': 'flexible',
  'work_hours': 8,
  'work_hours_period': 'day',
  'work_days': ['mon', 'tue'],
  'assets': ['aadhaar'],
  'qualifications': ['10th pass'],
  'certifications': ['NSQF certificate'],
  'requires_worker_fee': true,
  'worker_fee_amount': 500,
  'worker_fee_purpose': 'other',
  'worker_fee_note': 'Safety gear',
  'worker_fee_receiver': 'contractor',
  'hiring_urgency': 'immediate',
  ...extra,
};

Future<void> next(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

void main() {
  // The % bar became a 4-step stepper on 28 Nov 2026: a blank form opens on
  // step 1 with nothing ticked as done.
  testWidgets('a blank form opens on step 1 with no step ticked', (
    tester,
  ) async {
    await openForm(tester, const PostJobScreen(), (_) {});

    expect(find.textContaining('STEP 1 OF 4'), findsOneWidget);
    expect(find.byIcon(LucideIcons.check), findsNothing);
  });

  testWidgets('the preview shows what was filled in, and it is all sent', (
    tester,
  ) async {
    Json? saved;
    final asked = <Uri>[];
    await openForm(tester, PostJobScreen(job: EmployerJob.fromJson(job())), (
      request,
    ) {
      asked.add(request.url);
      if (request.method == 'PUT') saved = Json.from(jsonDecode(request.body));
    });
    for (var step = 0; step < 3; step++) {
      await next(tester);
    }

    for (final text in [
      '21–40 years',
      '2–5 years',
      '10th pass',
      'NSQF certificate',
      'Aadhaar card',
      'Safety gear',
      'Contractor / Agent',
      'Within 1–2 weeks',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.textContaining('Urgent'), findsNothing);
    expect(find.textContaining('karigars match'), findsNothing);
    expect(
      asked.any((url) => url.path.endsWith('/jobs/matching-karigars')),
      isTrue,
    );
    // The karigars come last, after the AI choices and the warning.
    expect(
      tester.getTopLeft(find.text('Karigars ready for this job')).dy,
      greaterThan(
        tester.getTopLeft(find.textContaining('Never ask a karigar')).dy,
      ),
    );

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!['area'], 'Malviya Nagar');
    expect(saved!['incentive_min'], 1000);
    expect(saved!['incentive_max'], 2500);
    expect(saved!['experience_min'], 2);
    expect(saved!['experience_max'], 5);
    expect(saved!['work_days'], ['mon', 'tue']);
    expect(saved!['assets'], ['aadhaar']);
    expect(saved!['qualifications'], ['10th pass']);
    expect(saved!['worker_fee_purpose'], 'other');
    expect(saved!['worker_fee_note'], 'Safety gear');
    expect(saved!['worker_fee_receiver'], 'contractor');
    expect(saved!['hiring_urgency'], 'soon');
    expect(saved!['contact_company'], 'Ramesh Textiles');
    expect(saved!['contact_email'], 'hr@ramesh.in');
  });

  testWidgets('overtime, PF, ESI, travel and stay are ticked one by one', (
    tester,
  ) async {
    Json? saved;
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({
            'perks': ['PF', 'Food'],
          }),
        ),
      ),
      (request) {
        if (request.method == 'PUT') {
          saved = Json.from(jsonDecode(request.body));
        }
      },
    );
    for (final extra in ['PF', 'Overtime pay', 'Accommodation']) {
      final box = find.widgetWithText(CheckboxListTile, extra);
      await tester.ensureVisible(box);
      await tester.tap(box);
      await tester.pumpAndSettle();
    }
    for (var step = 0; step < 3; step++) {
      await next(tester);
    }
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(
      saved!['perks'],
      unorderedEquals(['Food', 'Overtime pay', 'Accommodation']),
    );
  });

  testWidgets('core time longer than the flexible hours stops Next', (
    tester,
  ) async {
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({'work_hours': 4, 'core_start': '09:00', 'core_end': '19:00'}),
        ),
      ),
      (_) {},
    );
    await next(tester);
    await next(tester);
    expect(find.text('Total working hours *'), findsOneWidget);
    expect(find.text('Core working time'), findsOneWidget);
    expect(find.textContaining('can’t be more than'), findsWidgets);

    await next(tester);

    expect(find.textContaining('STEP 3 OF 4'), findsOneWidget);
  });

  testWidgets('rotational shifts have their time pickers', (tester) async {
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({
            'shift': 'rotational',
            'shift_timings': [
              {'start': '06:00', 'end': '14:00'},
            ],
          }),
        ),
      ),
      (_) {},
    );
    await next(tester);
    await next(tester);

    expect(find.text('1st shift'), findsOneWidget);
    expect(find.text('Add another shift'), findsOneWidget);
    await tester.tap(find.text('Add another shift'));
    await tester.pumpAndSettle();
    expect(find.text('2nd shift'), findsOneWidget);

    await next(tester);
    expect(
      find.textContaining('Give every shift a different From and To time.'),
      findsWidgets,
    );
  });

  testWidgets('an "other" fee needs its reason and a receiver', (tester) async {
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({'worker_fee_note': null, 'worker_fee_receiver': null}),
        ),
      ),
      (_) {},
    );
    await next(tester);
    await next(tester);
    await next(tester);

    expect(find.textContaining('STEP 3 OF 4'), findsOneWidget);
    expect(
      find.textContaining('Explain why this fee or deposit is required.'),
      findsWidgets,
    );
    expect(
      find.textContaining('Say who receives the fee or deposit.'),
      findsWidgets,
    );
  });

  testWidgets('typing in a field with an error keeps its focus', (
    tester,
  ) async {
    await openForm(
      tester,
      PostJobScreen(job: EmployerJob.fromJson(job({'worker_fee_note': null}))),
      (_) {},
    );
    await next(tester);
    await next(tester);
    await next(tester);
    final box = find.widgetWithText(
      TextField,
      'Why does the karigar have to pay this?',
    );
    await tester.tap(box);
    await tester.pump();
    tester.testTextInput.enterText('S');
    await tester.pump();

    // The error box went; the keyboard must still be typing into the field.
    expect(find.text('Please fix these details'), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isTrue);
    expect(
      tester
          .state<EditableTextState>(
            find.descendant(of: box, matching: find.byType(EditableText)),
          )
          .widget
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets('a job cannot be saved live without the whole contact', (
    tester,
  ) async {
    var saved = false;
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({
            'contact_mode': 'both',
            'contact_name': '',
            'contact_designation': '',
            'contact_phone': '',
            'contact_company': '',
            'contact_email': '',
            'contact_address': '',
          }),
        ),
      ),
      (request) => saved = saved || request.method == 'PUT',
    );
    for (var step = 0; step < 3; step++) {
      await next(tester);
    }

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(saved, isFalse);
    for (final message in [
      'Enter the contact person’s name.',
      'Enter the contact person’s designation.',
      'Enter a valid 10-digit mobile number.',
      'Enter the company name.',
      'Enter a valid contact email.',
      'Enter the company’s complete address.',
    ]) {
      expect(find.textContaining(message), findsWidgets, reason: message);
    }
  });

  testWidgets('an email that is not verified stops the save', (tester) async {
    var saved = false;
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({
            'contact_mode': 'call',
            'status': 'draft',
            'is_draft': true,
            'published_at': null,
          }),
        ),
      ),
      (request) => saved = saved || request.method == 'PUT',
    );
    for (var step = 0; step < 3; step++) {
      await next(tester);
    }

    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();

    expect(saved, isFalse);
    expect(
      find.textContaining('Verify your email using the code we sent.'),
      findsWidgets,
    );
  });

  testWidgets('apply in the app asks for no contact details', (tester) async {
    var saved = false;
    await openForm(
      tester,
      PostJobScreen(
        job: EmployerJob.fromJson(
          job({
            'contact_name': '',
            'contact_designation': '',
            'contact_phone': '',
            'contact_company': '',
            'contact_email': '',
            'contact_address': '',
          }),
        ),
      ),
      (request) => saved = saved || request.method == 'PUT',
    );
    for (var step = 0; step < 3; step++) {
      await next(tester);
    }

    expect(find.text('Contact person'), findsNothing);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(saved, isTrue);
  });
}
