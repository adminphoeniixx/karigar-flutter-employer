import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sign-up is pending until hiring_as is set', () {
    expect(employerNeedsRegistration({'hiring_as': null}), isTrue);
    expect(employerNeedsRegistration({'hiring_as': ''}), isTrue);
    expect(employerNeedsRegistration({'hiring_as': 'business'}), isFalse);
  });

  test('an individual with no company name is registered', () {
    expect(
      employerNeedsRegistration({
        'hiring_as': 'individual',
        'company_name': null,
      }),
      isFalse,
    );
  });

  test('older servers without hiring_as fall back to the company name', () {
    expect(employerNeedsRegistration({'company_name': null}), isTrue);
    expect(employerNeedsRegistration({'company_name': 'Sri Sai'}), isFalse);
  });

  test('no user (offline start) never blocks the app', () {
    expect(employerNeedsRegistration(null), isFalse);
  });

  group('business and legal name', () {
    const named = {
      'hiring_as': 'business',
      'company_name': 'Jaipur Looms',
      'legal_name': 'Jaipur Looms Pvt Ltd',
    };

    test('asked of a business that has none', () {
      expect(employerNeedsNames(named), isFalse);
      expect(employerNeedsNames({...named, 'legal_name': null}), isTrue);
      // An email saved as the company name, as on one live account.
      expect(
        employerNeedsNames({...named, 'company_name': 'shop0189@gmail.com'}),
        isTrue,
      );
    });

    test('not asked of an individual, a team member or before sign-up', () {
      expect(
        employerNeedsNames({
          'hiring_as': 'individual',
          'company_name': null,
          'legal_name': null,
        }),
        isFalse,
      );
      expect(
        employerNeedsNames({'hiring_as': 'business', 'company_name': 'X Co'}),
        isFalse,
      );
      expect(
        employerNeedsNames({'hiring_as': null, 'legal_name': null}),
        isFalse,
      );
      expect(employerNeedsNames(null), isFalse);
    });
  });
}
