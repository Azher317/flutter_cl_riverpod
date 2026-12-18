import 'package:app/core/config/debug_tools.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveStartRoute (INITIAL_ROUTE)', () {
    test('debug build with a path gives the path', () {
      expect(resolveStartRoute(debug: true, raw: '/settings'), '/settings');
    });
    test('release build gives null', () {
      expect(resolveStartRoute(debug: false, raw: '/settings'), isNull);
    });
    test('empty value gives null', () {
      expect(resolveStartRoute(debug: true, raw: ''), isNull);
    });
    test('a value without a leading / gives null', () {
      expect(resolveStartRoute(debug: true, raw: 'settings'), isNull);
    });
  });

  group('resolveMarionette (ENABLE_MARIONETTE)', () {
    test('debug build that asks for it gets it', () {
      expect(resolveMarionette(debug: true, requested: true), isTrue);
    });
    test('release build never gets it, even when asked', () {
      expect(resolveMarionette(debug: false, requested: true), isFalse);
    });
    test('debug build that does not ask does not get it', () {
      expect(resolveMarionette(debug: true, requested: false), isFalse);
    });
    test('the constant main.dart uses agrees with it', () {
      expect(
        marionetteEnabled,
        resolveMarionette(
          debug: kDebugMode,
          requested: const bool.fromEnvironment('ENABLE_MARIONETTE'),
        ),
      );
    });
  });
}
