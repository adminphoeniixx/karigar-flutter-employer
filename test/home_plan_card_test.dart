import 'package:employer_kariger_app/models/api_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the dashboard plan carries days, job posts and unlocks left', () {
    final data = DashboardData.fromJson({
      'plan': {
        'name': 'Standard',
        'ends_at': '2026-12-14T10:00:00+00:00',
        'days_left': 12,
        'renews': false,
        'job_posts': {'limit': 3, 'used': 1, 'remaining': 2},
        'unlocks': {'limit': 20, 'used': 5, 'remaining': 15},
      },
      'ai_credits': {'available': 196, 'minutes': 32, 'low': false},
    });

    expect(data.plan?.name, 'Standard');
    expect(data.plan?.daysLeft, 12);
    expect(data.plan?.renews, isFalse);
    expect(data.plan?.jobPosts?.remaining, 2);
    expect(data.plan?.unlocks?.used, 5);
    expect(data.aiCredits?.available, 196);
  });

  test('no plan and free AI calls leave both out', () {
    final data = DashboardData.fromJson({'plan': null, 'ai_credits': null});

    expect(data.plan, isNull);
    expect(data.aiCredits, isNull);
  });
}
