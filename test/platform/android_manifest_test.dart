// Rule: Android's predictive back works only when the app opts in to the
// back-invoked callback in its manifest (Android 13+; Flutter's
// PredictiveBackPageTransitionsBuilder relies on it).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the manifest opts in to the back-invoked callback', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final application = RegExp(
      r'<application\b[^>]*>',
      dotAll: true,
    ).firstMatch(manifest);
    expect(application, isNotNull);
    expect(
      application![0],
      contains('android:enableOnBackInvokedCallback="true"'),
    );
  });
}
