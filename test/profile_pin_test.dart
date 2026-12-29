import 'dart:async';
import 'dart:convert';

import 'package:employer_kariger_app/controllers/auth_controller.dart';
import 'package:employer_kariger_app/controllers/employer_controllers.dart';
import 'package:employer_kariger_app/core/api/api_client.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/screens/profile/profile_edit_screen.dart';
import 'package:employer_kariger_app/services/employer_api_service.dart';
import 'package:employer_kariger_app/widgets/location_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:geocoding_android/geocoding_android.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

/// 28 Dec 2026: a shop without a saved pin was shown in Chennai, and Save
/// stored that as its place.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GeocodingAndroid.registerWith();

  Future<Map<String, dynamic>> save(
    WidgetTester tester, {
    Map<String, dynamic> profile = const {},
    List<Object?>? found,
    LatLng? tapped,
  }) async {
    final searched = Completer<void>();
    const geocoder = MethodChannel('flutter.baseflow.com/geocoding');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(geocoder, (
      call,
    ) async {
      if (found == null) throw PlatformException(code: 'NOT_FOUND');
      if (tapped != null) await searched.future;
      return found;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        geocoder,
        null,
      ),
    );
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Map<String, dynamic>? sent;
    final api = EmployerApiService(
      ApiClient(
        client: MockClient((request) async {
          if (request.method != 'GET') {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
          }
          return http.Response(
            jsonEncode({
              'data': {
                'id': 1,
                'name': 'Anil',
                'hiring_as': 'individual',
                'state': 'Rajasthan',
                'city': 'Jodhpur',
                ...profile,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        baseUrl: 'https://example.com/api/v1',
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
        child: const MaterialApp(home: ProfileEditScreen()),
      ),
    );
    await tester.pumpAndSettle();
    if (tapped != null) {
      tester.widget<LocationMap>(find.byType(LocationMap)).onLocationChanged!(
        tapped,
      );
      searched.complete();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Save Profile'));
    await tester.pumpAndSettle();
    expect(sent, isNotNull);
    return sent!;
  }

  testWidgets('no pin and no answer from the map search: none is sent', (
    tester,
  ) async {
    final sent = await save(tester);
    expect(sent.containsKey('latitude'), isFalse);
    expect(sent.containsKey('longitude'), isFalse);
    expect(sent['city'], 'Jodhpur');
  });

  testWidgets('no pin: the town on the map is offered and saved', (
    tester,
  ) async {
    final sent = await save(
      tester,
      found: [
        {'latitude': 26.2389, 'longitude': 73.0243, 'timestamp': 0},
      ],
    );
    expect(sent['latitude'], 26.2389);
    expect(sent['longitude'], 73.0243);
  });

  testWidgets('a pin tapped on the map beats a slow answer', (tester) async {
    final sent = await save(
      tester,
      found: [
        {'latitude': 26.2389, 'longitude': 73.0243, 'timestamp': 0},
      ],
      tapped: const LatLng(26.3, 73.1),
    );
    expect(sent['latitude'], 26.3);
    expect(sent['longitude'], 73.1);
  });

  testWidgets('a saved pin goes back as it was', (tester) async {
    final sent = await save(
      tester,
      profile: {'latitude': 26.29, 'longitude': 73.03},
      found: [
        {'latitude': 1.0, 'longitude': 1.0, 'timestamp': 0},
      ],
    );
    expect(sent['latitude'], 26.29);
    expect(sent['longitude'], 73.03);
  });

  testWidgets('the area is saved with the address', (tester) async {
    final sent = await save(tester, profile: {'area': 'Shastri Nagar'});
    expect(sent['area'], 'Shastri Nagar');
  });
}
