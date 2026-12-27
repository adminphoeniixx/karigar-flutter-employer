import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/core/api/api_exception.dart';
import 'package:employer_kariger_app/core/app_version.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The app always said it was 1.0.0, so raising the latest version in the
  // admin panel would have shown the update message on the newest build too.
  test('the update check sends the version that is installed', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Super Karigar Employer',
      packageName: 'com.superkarigar.employerapp',
      version: '1.0.4',
      buildNumber: '26',
      buildSignature: '',
    );
    Uri? asked;
    final api = EmployerApiService(
      ApiClient(
        client: MockClient((request) async {
          asked = request.url;
          return http.Response(jsonEncode({'update_available': false}), 200);
        }),
      ),
    );
    await api.appUpdate(
      platform: 'android',
      version: await installedAppVersion(),
    );

    expect(asked!.queryParameters['version'], '1.0.4');
  });

  test('Update opens the Play Store when the server has no link', () {
    expect(
      appStoreUrl(null),
      'https://play.google.com/store/apps/details?id=com.superkarigar.employerapp',
    );
    expect(appStoreUrl('https://example.com/app'), 'https://example.com/app');
  });

  test('a server that never answers ends in a message, not a spinner', () {
    final client = ApiClient(
      client: MockClient((_) => Completer<http.Response>().future),
    );
    expect(
      client.get('/employer/jobs'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          slowServerMessage,
        ),
      ),
    );
  }, timeout: const Timeout(Duration(seconds: 45)));

  test('no version is typed into the code by hand', () {
    final typed = RegExp(r"v\d+\.\d+\.\d+'|'\d+\.\d+\.\d+'");
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      expect(
        typed.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: '${file.path} has a fixed app version',
      );
    }
  });
}
