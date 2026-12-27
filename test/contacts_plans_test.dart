import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/screens/profile/plans_screen.dart';
import 'package:employer_kariger_app/widgets/contact_actions.dart';
import 'package:employer_kariger_app/screens/dashboard/notifications_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:employer_kariger_app/core/api/api_exception.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/workers/contacts_view.dart';
import 'package:employer_kariger_app/screens/workers/workers_screen.dart';
import 'billing_drafts_test.dart' show harness, service, jsonResponse;

void main() {
  testWidgets(
    'plans render all server plans without showing a stale payment error',
    (tester) async {
      const channel = MethodChannel('razorpay_flutter');
      var recovered = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'resync' && !recovered) {
          recovered = true;
          return {
            'type': 1,
            'data': {'code': 0, 'message': 'undefined'},
          };
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final api = service(
        (_) async => jsonResponse({
          'plans': [
            for (final name in ['Basic', 'Standard', 'Pro', 'Enterprise'])
              {
                'name': name,
                'price': 499,
                'purchasable': false,
                'feature_list': ['$name contact allowance'],
              },
          ],
        }),
      );
      await tester.pumpWidget(harness(api, const PlansScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      for (final name in ['Basic', 'Standard', 'Pro', 'Enterprise']) {
        await tester.scrollUntilVisible(
          find.text('$name contact allowance'),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('$name contact allowance'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('job plan card shows pricing, plan length and job live length', (
    tester,
  ) async {
    final api = service(
      (_) async => jsonResponse({
        'plans': [
          {
            'id': 3,
            'name': '3 Months',
            'tagline': 'Steady hiring through the quarter',
            'price': 3649,
            'mrp': 4194,
            'discount_percent': 13,
            'interval_label': '90 days',
            'duration_days': 90,
            'job_live_days': 15,
            'purchasable': false,
            'feature_list': ['6 job posts'],
          },
        ],
      }),
    );
    await tester.pumpWidget(harness(api, const PlansScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Steady hiring through the quarter'), findsOneWidget);
    expect(find.text('MRP ₹4,194'), findsOneWidget);
    expect(find.text('13% OFF'), findsOneWidget);
    // No "/ 90 days" after the price, like the website.
    expect(find.text('Valid for 90 days'), findsOneWidget);
    expect(find.text('Each job stays live for 15 days'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('cancelled current plan remains visible through its end date', (
    tester,
  ) async {
    final api = service(
      (_) async => jsonResponse({
        'current': {
          'id': 41,
          'plan': 'Basic',
          'status': 'cancelled',
          'ends_at': '2026-11-19T10:00:00+00:00',
        },
        'plans': [
          {
            'id': 7,
            'name': 'Basic',
            'price': 499,
            'purchasable': true,
            'recommended': true,
            'badge': 'Best seller',
            'feature_list': ['1 job post in 30 days', 'Priority support'],
          },
        ],
      }),
    );
    await tester.pumpWidget(harness(api, const PlansScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Current plan: Basic'), findsOneWidget);
    expect(find.textContaining('will not renew'), findsOneWidget);
    expect(find.text('CURRENT PLAN'), findsOneWidget);
    expect(find.text('Best seller'), findsOneWidget);
    expect(find.text('1 job post in 30 days'), findsOneWidget);
    expect(find.text('Priority support'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('recommended plan uses its admin-defined badge', (tester) async {
    final api = service(
      (_) async => jsonResponse({
        'plans': [
          {
            'id': 7,
            'name': 'Growth',
            'price': 999,
            'purchasable': false,
            'recommended': true,
            'badge': 'Best seller',
            'feature_list': const [],
          },
        ],
      }),
    );
    await tester.pumpWidget(harness(api, const PlansScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Best seller'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('plans shows AI call packs from its own catalog response', (
    tester,
  ) async {
    final api = service(
      (_) async => jsonResponse({
        'plans': [],
        'ai_credits': {'available': 50, 'minutes': 50},
        'ai_call_packs': [
          {
            'id': 9,
            'type': 'ai_calls',
            'name': 'Starter',
            'price_with_gst': 588.82,
            'total_credits': 40,
            'minutes': 40,
            'popular': true,
          },
        ],
        'ai_call_rules': ['1 credit = 1 minute of AI calling.'],
        'can_buy_ai_credits': true,
      }),
    );
    await tester.pumpWidget(harness(api, const PlansScreen()));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    await tester.tap(find.text('AI calls'));
    await tester.pumpAndSettle();
    expect(find.text('AI call packs'), findsOneWidget);
    expect(find.text('Starter'), findsOneWidget);
    expect(find.text('40 credits · ≈ 40 min of calls'), findsOneWidget);
    expect(find.text('₹588.82 incl. GST'), findsOneWidget);
    expect(find.text('Buy credits'), findsOneWidget);
  });
  testWidgets('plan reminder opens database plans and uses the server title', (
    tester,
  ) async {
    final api = service((request) async {
      if (request.url.path.endsWith('/notifications')) {
        return jsonResponse({
          'notifications': {
            'data': [
              {
                'id': 12,
                'type': 'plan.reminder',
                'title': 'Your plan ends on 26 Oct 2026',
                'message': 'Database access will stop soon.',
                'plan_type': 'database',
                'read': false,
              },
            ],
          },
        });
      }
      if (request.url.path.endsWith('/read')) return jsonResponse({});
      return jsonResponse({'plans': []});
    });
    await tester.pumpWidget(harness(api, const NotificationsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Your plan ends on 26 Oct 2026'), findsOneWidget);

    await tester.tap(find.text('Your plan ends on 26 Oct 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Plans & Karigar Database'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('unlock uses profile ID and preserves business error code', () async {
    final api = service((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/employer/workers/41/unlock');
      return jsonResponse({
        'message': 'undefined',
        'code': 'unlock_limit_reached',
      }, 422);
    });
    await expectLater(
      api.unlockWorker(41),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'unlock_limit_reached')
            .having((e) => e.message, 'message', isNot('undefined')),
      ),
    );
  });
  test(
    'contact permissions and cycle renewal parse independently of phone',
    () {
      final worker = WorkerProfile.fromJson({
        'id': 41,
        'user_id': 88,
        'can_unlock': true,
        'contact_unlocked': false,
        'phone': null,
      });
      expect(worker.canUnlock, isTrue);
      expect(worker.contactUnlocked, isFalse);
      expect(worker.locked, isTrue);
      final credits = UnlockSummary.fromJson({
        'unmetered': true,
        'plan_remaining': null,
        'unlocks_reset_at': '2026-10-02T07:14:09Z',
      });
      expect(credits.unmetered, isTrue);
      expect(credits.unlocksResetAt?.month, 10);
    },
  );
  testWidgets(
    'contacts paginate, search from first page, and fit narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <Uri>[];
      final api = service((request) async {
        requests.add(request.url);
        final page = request.url.queryParameters['page'] ?? '1';
        return jsonResponse({
          'contacts': {
            'data': [
              {
                'profile_id': 41,
                'worker_id': 88,
                'name': 'Worker $page',
                'phone': '9876543210',
                'email': 'worker@example.com',
                'skills': ['Electrical Wiring', 'Waterproofing', 'Carpentry'],
              },
            ],
            'last_page': 2,
          },
          'usage': {
            'plan': 'Standard',
            'limit': 60,
            'used': 2,
            'remaining': 58,
            'used_database': 1,
            'used_applicants': 1,
            'database_total': 2,
            'applicants_total': 1,
          },
        });
      });
      await tester.pumpWidget(
        harness(
          api,
          Scaffold(
            body: ContactsView(source: 'database', onUsage: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Worker 1'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Load more'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['page'], '2');
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byType(TextField),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'Meena');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['q'], 'Meena');
      expect(requests.last.queryParameters['page'], '1');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('worker directory automatically appends the next server page', (
    tester,
  ) async {
    final requests = <Uri>[];
    final api = service((request) async {
      requests.add(request.url);
      final page = request.url.queryParameters['page'] ?? '1';
      if (request.url.path.endsWith('/reference')) {
        return jsonResponse({'job_categories': []});
      }
      return jsonResponse({
        'workers': {
          'data': [
            {
              'id': int.parse(page),
              'user_id': int.parse(page),
              'name': 'Directory worker $page',
              'skills': ['Weaving'],
            },
          ],
          'total': 2,
          'current_page': int.parse(page),
          'last_page': 2,
        },
      });
    });
    await tester.pumpWidget(harness(api, const WorkersScreen(initialTab: 0)));
    await tester.pumpAndSettle();
    expect(find.text('Directory worker 1'), findsOneWidget);
    expect(requests.last.queryParameters['page'], '2');
    expect(find.text('Directory worker 1'), findsOneWidget);
    expect(find.text('Directory worker 2'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('directory unlock refreshes contact and counts', (tester) async {
    bool unlocked = false;
    final api = service((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/employer/workers/41/unlock');
        unlocked = true;
        return jsonResponse({
          'worker': {'phone': '9876543210'},
        });
      }
      if (request.url.path.endsWith('dashboard')) return jsonResponse({});
      return jsonResponse({
        'workers': {
          'data': [
            {
              'id': 41,
              'user_id': 88,
              'name': 'Meena Devi',
              'skills': ['Weaving'],
              'can_unlock': !unlocked,
              'contact_unlocked': unlocked,
              'phone': unlocked ? '9876543210' : null,
            },
          ],
          'total': 1,
        },
        'contact_counts': {
          'database_total': unlocked ? 1 : 0,
          'applicants_total': 0,
        },
      });
    });
    await tester.pumpWidget(harness(api, const WorkersScreen(initialTab: 0)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock contact'));
    await tester.pumpAndSettle();
    // An unlock asks first since 3 Dec 2026.
    await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
    expect(find.text('9876543210'), findsOneWidget);
    expect(find.text('Database · 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a number refused until the business is verified leads there', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        service((_) async => jsonResponse({})),
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showContactError(
              context,
              const ApiException(
                'Verify your business (PAN / GST) to open karigar numbers.',
                code: 'verification_required',
              ),
            ),
            child: const Text('Unlock'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(
      find.text('Verify your business (PAN / GST) to open karigar numbers.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Verify business'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(KycScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
