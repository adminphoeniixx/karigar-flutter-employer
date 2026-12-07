import 'package:flutter_test/flutter_test.dart';
import 'package:employer_kariger_app/core/data.dart';
import 'package:employer_kariger_app/models/api_models.dart';

void main() {
  test('a decimal wage sent as a string still counts, with its pay mode', () {
    expect(asInt('800.00'), 800);
    expect(asInt('12'), 12);
    expect(asInt(null), 0);
    expect(payText(asInt('800.00'), 'daily'), contains('800'));
  });
}
