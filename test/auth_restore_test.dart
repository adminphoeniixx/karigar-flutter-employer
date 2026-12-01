import 'dart:convert';
import 'dart:io';

import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An app start with a saved token, where `/auth/me` answers with [handler].
Future<(AuthController, bool)> restoreWith(
  Future<http.Response> Function(http.Request) handler,
) async {
  SharedPreferences.setMockInitialValues({'employer_auth_token': 'saved'});
  final auth = AuthController(
    EmployerApiService(ApiClient(client: MockClient(handler))),
  );
  final restored = await auth.restore();
  return (auth, restored);
}

Future<String?> savedToken() async =>
    (await SharedPreferences.getInstance()).getString('employer_auth_token');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a valid token restores the session and the user', () async {
    final (auth, restored) = await restoreWith(
      (_) async => http.Response(
        jsonEncode({
          'user': {'id': 7, 'role': 'employer'},
        }),
        200,
      ),
    );

    expect(restored, isTrue);
    expect(auth.authenticated, isTrue);
    expect(auth.user?['id'], 7);
    expect(await savedToken(), 'saved');
  });

  test('a 401 signs the user out', () async {
    final (auth, restored) = await restoreWith(
      (_) async =>
          http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401),
    );

    expect(restored, isFalse);
    expect(auth.authenticated, isFalse);
    expect(await savedToken(), isNull);
  });

  test('no internet keeps the session', () async {
    final (auth, restored) = await restoreWith(
      (_) async => throw const SocketException('Network is unreachable'),
    );

    expect(restored, isTrue);
    expect(auth.authenticated, isTrue);
    expect(await savedToken(), 'saved');
  });

  for (final status in [403, 500, 503]) {
    test('a $status from the server keeps the session', () async {
      final (auth, restored) = await restoreWith(
        (_) async => http.Response(jsonEncode({'message': 'Oops'}), status),
      );

      expect(restored, isTrue);
      expect(auth.authenticated, isTrue);
      expect(await savedToken(), 'saved');
    });
  }

  test('a broken response body keeps the session', () async {
    final (auth, restored) = await restoreWith(
      (_) async => http.Response('<html>Bad gateway</html>', 200),
    );

    expect(restored, isTrue);
    expect(auth.authenticated, isTrue);
  });

  /// An offline start of a phone that remembers [user].
  Future<AuthController> offlineStartRemembering(
    Map<String, dynamic> user,
  ) async {
    SharedPreferences.setMockInitialValues({
      'employer_auth_token': 'saved',
      'employer_user': jsonEncode(user),
    });
    final auth = AuthController(
      EmployerApiService(
        ApiClient(
          client: MockClient(
            (_) async => throw const SocketException('Network is unreachable'),
          ),
        ),
      ),
    );
    await auth.restore();
    return auth;
  }

  test('an offline start still sends a half-done sign-up back to it', () async {
    final auth = await offlineStartRemembering({'id': 7, 'hiring_as': null});

    expect(employerNeedsRegistration(auth.user), isTrue);
  });

  test('finishing sign-up is remembered for the next offline start', () async {
    final auth = await offlineStartRemembering({'id': 7, 'hiring_as': null});
    await auth.signupFinished('individual');

    final kept = (await SharedPreferences.getInstance()).getString(
      'employer_user',
    );
    expect(employerNeedsRegistration(jsonDecode(kept!)), isFalse);
    expect(employerNeedsRegistration(auth.user), isFalse);
  });

  test('signing out forgets the remembered user', () async {
    final auth = await offlineStartRemembering({'id': 7, 'hiring_as': null});
    auth.clearSession();
    await Future<void>.delayed(Duration.zero);

    expect(
      (await SharedPreferences.getInstance()).getString('employer_user'),
      isNull,
    );
  });
}
